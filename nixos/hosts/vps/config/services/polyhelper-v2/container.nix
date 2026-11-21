{
    lib,
    pkgs,
    inputs,
    system,
    ...
}:
{
    systemd.services.polyhelper = {
        wantedBy = [ "multi-user.target" ];

        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];

        # Don't crash-loop before an admin has written the config
        unitConfig.ConditionPathExists = "/var/lib/private/polyhelper-v2/config.json";

        serviceConfig = {
            # The bot works relative to its working directory: config.json, data/, and the links to
            # its code that the package's wrapper creates there
            ExecStart = lib.getExe inputs.polyhelper.packages.${system}.default;
            WorkingDirectory = "%S/polyhelper-v2";

            DynamicUser = true;
            StateDirectory = "polyhelper-v2";
            # Files placed by hand are owned by root, so hand everything to the service's user
            ExecStartPre = "+${lib.getExe' pkgs.coreutils "chown"} -R --reference=%S/polyhelper-v2 %S/polyhelper-v2";

            # Also covers the bot exiting with 1 after migrating its config, which it expects to restart it
            Restart = "on-failure";
            RestartSec = "5s";
        };
    };
}
