{ config, lib, ... }:
let
    cfg = config.custom.services.nginx;
    certUnits = builtins.map (name: "acme-order-renew-${name}.service") (
        builtins.attrNames config.custom.certificates
    );
in
{
    options.custom.services.nginx.config = lib.mkOption {
        description = "The host's virtual hosts, as a module for the reverse proxy container, which is only created when this is set";
        default = null;
        type = lib.types.nullOr lib.types.deferredModule;
    };

    config = lib.mkIf (cfg.config != null) {
        custom.nixos-containers.containers.nginx = {
            config.imports = [
                ./container.nix
                cfg.config
            ];

            forwardedPorts.tcp = [
                80
                443
            ];
        };

        # Certificates are issued by the host, and read-only in the container
        containers.nginx.bindMounts."/var/lib/acme" = {
            hostPath = "/var/lib/acme";
            mountPoint =
                "/var/lib/acme" + (if config.containers.nginx.privateUsers == "pick" then ":idmap" else "");
            isReadOnly = true;
        };
        security.acme.defaults.postRun = "systemctl --machine=nginx reload nginx.service || true";

        systemd.services."container@nginx" = {
            # Switch the running container (so nginx reloads and drains old workers) instead of restarting it,
            # which would drop every websocket at once. Changes to the container's mounts or network still need
            # a manual `systemctl restart container@nginx`
            reloadIfChanged = true;
            # Not a hard dependency, so a failing renewal doesn't keep the proxy from starting
            after = certUnits;
            wants = certUnits;

            serviceConfig.MemorySwapMax = 0;
        };
    };
}
