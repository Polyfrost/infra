{
    lib,
    inputs,
    system,
    modmailInstance,
    ...
}:
{
    systemd.services.modmail = {
        wantedBy = [ "multi-user.target" ];

        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];

        # Retry with backoff instead of giving up while plus or Discord is unreachable
        startLimitIntervalSec = 0;

        environment = {
            # Copied in by hand, see ./default.nix
            POINTER_MODEL_DIR = "/var/lib/pointer-model";
        }
        // modmailInstance.environment;

        serviceConfig = {
            EnvironmentFile = "/run/host/credentials/${modmailInstance.name}.secrets.env";

            DynamicUser = true;

            Restart = "on-failure";
            RestartSec = "5s";

            ExecStart = lib.getExe inputs.${modmailInstance.flakeInput}.packages.${system}.default;
        };
    };
}
