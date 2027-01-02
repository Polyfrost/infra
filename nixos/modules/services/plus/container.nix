{
    config,
    lib,
    inputs,
    system,
    ips,
    plusInstance,
    ...
}:
let
    pkgs' = inputs.${plusInstance.flakeInput}.packages.${system};
    # Newer plus-backend renders in-process (plusrenderer) and no longer ships render-service.
    hasRenderService = pkgs' ? render-service;
    # Unmodified, so it comes from Cachix: building it here needs over 10 GB of memory
    plus = pkgs'.default;

    # For jobs that may be slow but must never slow plus down
    backgroundLimits = {
        CPUQuota = "25%";
        CPUWeight = "idle";
        IOWeight = 1;
        MemoryHigh = "384M";
        MemoryMax = "512M";
        MemorySwapMax = 0;
        TasksMax = 64;
    };
in
{
    # Plus's sqlx pool drops and reopens connections under load (acquire timeout, 30 min lifetime). Straight
    # to postgres that floods the postmaster's accept queue with abandoned connections, and the pool never
    # refills (2026-12-17 outage). pgbouncer accepts instantly and keeps its server connections warm.
    services.pgbouncer = {
        enable = true;
        settings = {
            databases.${plusInstance.name} =
                "host=${ips.v6.containers.postgres} port=5432 dbname=${plusInstance.name} user=${plusInstance.name}";
            pgbouncer = {
                listen_addr = "127.0.0.1";
                listen_port = 6432;
                # Only reachable from inside this container; postgres trusts the container's address
                auth_type = "any";
                # Session mode keeps sqlx's prepared statements valid
                pool_mode = "session";
                # Matches plus's own pool (DATABASE_MAX_CONNECTIONS below); postgres allows 100 in total
                default_pool_size = 60;
                max_client_conn = 500;
                track_extra_parameters = "IntervalStyle, extra_float_digits";
            };
        };
    };

    systemd.services.plus = {
        wantedBy = [ "multi-user.target" ];

        # Wait for eth0 to get its global address before connecting to postgres
        after = [
            "network-online.target"
            "pgbouncer.service"
        ];
        wants = [
            "network-online.target"
            "pgbouncer.service"
        ];

        # Retry with backoff instead of giving up on a transient DB failure.
        startLimitIntervalSec = 0;

        environment = {
            BIND_ADDR = "[::]:8080";
            # Prometheus metrics, scraped by VictoriaMetrics in the monitoring container. nginx only proxies 8080
            METRICS_ADDR = "[::]:9091";
            # The support system only runs where the instance opts in (plus versions before this setting always run it)
            SUPPORT_ENABLED = lib.boolToString (plusInstance.support or false);
            CLIENT_IP_SOURCE = "XRealIp";
            # Through the local pgbouncer below (database and user are named after the container)
            DATABASE_URL = "postgresql://${plusInstance.name}@127.0.0.1:6432/${plusInstance.name}?sslmode=disable";
            # Keep equal to pgbouncer's default_pool_size above. Plus versions before this setting ignore it and use 30
            DATABASE_MAX_CONNECTIONS = "60";

            S3_BUCKET_REGION = "auto";
            # debug floods journald under load, which then drops the lines that matter. The pool-wait warnings are
            # covered by the plus_db_pool_* metrics
            RUST_LOG = "info,sqlx=warn,sqlx::pool::acquire=error";

            # Admin-panel settings; StateDirectory below makes it writable under DynamicUser
            SETTINGS_PATH = "/var/lib/plus/settings.json";

            # Instance name matches its subdomain (plus, plus-staging)
            OIDC_ISSUER = "https://${plusInstance.name}.polyfrost.org/";

            SPECIAL_CHAT_TARGETS = builtins.concatStringsSep "," [
                "a5331404-0e77-440e-8bef-24c071dac1ae"
                "f247be7c-5b82-41c6-9148-793ded77e71f"
            ];
            SPECIAL_CHAT_AUTO_REPLY = ''
                hey, we're the owners of oneclient. thank you so much for using our open-source products.
                if you have any suggestions or questions or issues you're having, you can join our discord at discord.gg/polyfrost.
                also, you can message us directly here! you can only send 1 message per 3 days, so be wise with what you say (but feel free to send us anything you feel is "dumb", we like hearing stuff like that)'';
        }
        // lib.optionalAttrs hasRenderService { RENDER_SERVICE_URL = "http://127.0.0.1:8090"; }
        # Per-instance settings from the host (payment provider, URLs, S3 bucket, ...)
        // plusInstance.environment;

        serviceConfig = {
            EnvironmentFile = "/run/host/credentials/${plusInstance.name}.secrets.env";

            User = "plus";
            Group = "plus";
            DynamicUser = true;
            StateDirectory = "plus";

            # plus turns websockets away 2048 short of this, rather than running out of files
            LimitNOFILE = 524288;

            Restart = "on-failure";
            RestartSec = "5s";

            ExecStart = "${lib.getExe plus} serve";
        };
    };

    # Builds player data exports (GDPR), which staff queue in the admin panel. Running out of memory only fails the
    # export
    systemd.services.plus-exports = lib.mkIf (plusInstance.exports or false) {
        wantedBy = [ "multi-user.target" ];
        after = [
            "network-online.target"
            "pgbouncer.service"
        ];
        wants = [
            "network-online.target"
            "pgbouncer.service"
        ];
        startLimitIntervalSec = 0;

        environment = {
            inherit (config.systemd.services.plus.environment) DATABASE_URL S3_BUCKET_REGION RUST_LOG;
            # On disk: /tmp may be memory, which would count towards MemoryMax
            TMPDIR = "%C/plus-exports";
        }
        // plusInstance.environment;

        serviceConfig = {
            EnvironmentFile = "/run/host/credentials/${plusInstance.name}.secrets.env";

            DynamicUser = true;
            CacheDirectory = "plus-exports";
            CacheDirectoryMode = "0700";

            # The largest zip or stored file
            LimitFSIZE = "20G";

            Restart = "always";
            RestartSec = "30s";

            ExecStart = "${lib.getExe plus} export-worker";
        }
        // backgroundLimits;
    };

    # Deletes personal data past its time limit
    systemd.services.plus-retention = lib.mkIf (plusInstance.retention or false) {
        # Clear of the Postgres backups at 00:30 and 06:30
        startAt = "*-*-01 03:00 UTC";
        after = [
            "network-online.target"
            "pgbouncer.service"
        ];
        wants = [
            "network-online.target"
            "pgbouncer.service"
        ];

        environment = {
            inherit (config.systemd.services.plus.environment) DATABASE_URL RUST_LOG;
        };

        serviceConfig = {
            Type = "oneshot";
            DynamicUser = true;
            ExecStart = "${lib.getExe plus} enforce-retention";
        }
        // backgroundLimits;
    };

    systemd.services.plus-render = lib.mkIf hasRenderService {
        wantedBy = [ "multi-user.target" ];
        before = [ "plus.service" ];

        environment = {
            PORT = "8090";
            # for chromium
            HOME = "%t/plus-render";
        };

        serviceConfig = {
            User = "plus";
            Group = "plus";
            DynamicUser = true;

            Restart = "on-failure";
            RestartSec = "5s";

            RuntimeDirectory = "plus-render";

            ExecStart = lib.getExe pkgs'.render-service;
        };
    };
}
