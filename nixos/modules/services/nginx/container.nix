{
    lib,
    ips,
    pkgs,
    ...
}:
let
    # From https://www.cloudflare.com/ips-v4 and ips-v6. Requests from ranges missing here would be attributed
    # to Cloudflare rather than to the client, so refresh it if Cloudflare adds any (it rarely does)
    cloudflareIps = lib.splitString "\n" (lib.trim (builtins.readFile ./cloudflare-ips.txt));

    # Give an HTTP cat on any errors nginx itself generates (upstreams' own errors are passed through)
    errorCodes = [
        400
        403
        404
        405
        500
        502
        503
        504
    ];
    errorPages = pkgs.linkFarm "nginx-error-pages" (
        builtins.map (code: {
            name = "${toString code}.html";
            path = pkgs.writeText "${toString code}.html" ''<!DOCTYPE html><html><head><title>Error :(</title></head><body><img src="https://http.cat/${toString code}" alt="cat"></body></html>'';
        }) errorCodes
    );
in
{
    networking.hosts =
        let
            mkHosts =
                containerIps:
                lib.mapAttrs' (name: value: lib.attrsets.nameValuePair value [ "${name}.containers" ]) containerIps;
        in
        (mkHosts ips.v4.containers)
        // (mkHosts ips.v6.containers)
        // {
            "${ips.v4.host}" = [ "host.containers" ];
            "${ips.v6.host}" = [ "host.containers" ];
        };

    # Every proxied websocket takes an outgoing port per upstream address, and the default range (28k) ran out
    # during a reconnect surge
    boot.kernel.sysctl."net.ipv4.ip_local_port_range" = "10240 65535";

    # Grant access to the host's certificates
    users.groups.acme.gid = 2080;
    users.users.nginx.extraGroups = [ "acme" ];

    services.nginx = {
        enable = true;
        # Reload (draining old workers) on config changes, so websockets don't all reconnect at once.
        # Only helps when the container itself isn't restarted
        enableReload = true;

        recommendedTlsSettings = true;

        # Each websocket takes two connections (client and upstream)
        eventsConfig = "worker_connections 65536;";
        appendConfig = ''
            worker_rlimit_nofile 262144;
            # How long connections on old workers get after a reload. Each draining generation costs ~2 GB,
            # and an hour of two stacked generations swapped the 16 GB host to a halt (2026-12-17)
            worker_shutdown_timeout 10m;
        '';

        # Uploads (reposilite, cosmetics) are limited by the services themselves
        clientMaxBodySize = "0";

        commonHttpConfig = ''
            ${lib.concatMapStringsSep "\n" (range: "set_real_ip_from ${range};") cloudflareIps}
            real_ip_header X-Forwarded-For;
            real_ip_recursive on;

            # Unlike NixOS' $connection_upgrade, keeps upstream connections alive when not upgrading
            map $http_upgrade $upstream_connection {
                default upgrade;
                "" "";
            }

            # proxy_set_header isn't merged, so locations must not set their own
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $upstream_connection;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $host;

            # Stream in both directions
            proxy_buffering off;
            proxy_request_buffering off;

            gzip on;
            gzip_vary on;
            gzip_proxied any;
            gzip_min_length 512;
            gzip_types text/plain text/css text/xml text/javascript application/javascript application/json
                application/manifest+json application/xml application/rss+xml application/atom+xml
                application/wasm image/svg+xml font/ttf font/otf;

            # Add to the headers of the level above, rather than replacing them
            add_header_inherit merge;
            add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;

            absolute_redirect off;
            ${lib.concatMapStringsSep "\n" (
                code: "error_page ${toString code} /.errors/${toString code}.html;"
            ) errorCodes}
        '';

        # Refuse unknown hosts
        virtualHosts."_" = {
            default = true;
            rejectSSL = true;
            locations."/".return = "404";
        };
    };

    systemd.services.nginx.serviceConfig.LimitNOFILE = 262144;

    # Uses a certificate from the host's custom.certificates
    _module.args.useCertificate = name: {
        sslCertificate = "/var/lib/acme/${name}/fullchain.pem";
        sslCertificateKey = "/var/lib/acme/${name}/key.pem";
    };

    # Every virtual host serves the error pages
    _module.args.errorLocation."/.errors/" = {
        alias = "${errorPages}/";
        extraConfig = "internal;";
    };
}
