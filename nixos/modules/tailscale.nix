# This module provides some more convienient options for sepecifying tailscale options
{ lib, config, ... }:
{
    options = {
        services.tailscale.custom = {
            enableSsh = lib.mkEnableOption "tailscale SSH";
            acceptDns = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Whether or not to accept the tailnet's DNS configuration";
            };
            acceptRoutes = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Whether or not to accept the tailnet's subnet router configurations";
            };
            advertiseExitNode = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Whether or not to allow using this device as an exit node";
            };
            advertiseRoutes = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "A list of subnets to advertise to the tailnet";
            };
            advertiseTags = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "A list of tags (without the tag: prefix) to assign to this device";
            };
        };
    };

    config =
        let
            cfg = config.services.tailscale.custom;
        in
        lib.mkIf (config.services.tailscale.enable) {
            # `tailscale up` (extraUpFlags) only runs while the node is logged out, so anything that can
            # change after the first login has to go through `tailscale set`, which runs on every boot
            services.tailscale.extraSetFlags = [
                "--ssh=${lib.boolToString cfg.enableSsh}"
                "--accept-dns=${lib.boolToString cfg.acceptDns}"
                "--accept-routes=${lib.boolToString cfg.acceptRoutes}"
                "--advertise-exit-node=${lib.boolToString cfg.advertiseExitNode}"
                # Always passed, so removing every route also clears them on the node
                "--advertise-routes=${builtins.concatStringsSep "," cfg.advertiseRoutes}"
            ];
            # Tags can only be set by `tailscale up`
            services.tailscale.extraUpFlags = lib.optional (
                (builtins.length cfg.advertiseTags) > 0
            ) "--advertise-tags=${builtins.concatStringsSep "," (builtins.map (t: "tag:" + t) cfg.advertiseTags)}";

            # Stay active after running, so a deploy that changes the flags reruns it
            systemd.services.tailscaled-set.serviceConfig.RemainAfterExit = true;
        };
}
