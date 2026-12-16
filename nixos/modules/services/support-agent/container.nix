{
    lib,
    inputs,
    system,
    supportAgentInstance,
    ...
}:
{
    systemd.services.support-agent = {
        wantedBy = [ "multi-user.target" ];

        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];

        # Retry with backoff instead of giving up while plus is unreachable
        startLimitIntervalSec = 0;

        environment = supportAgentInstance.environment;

        serviceConfig = {
            EnvironmentFile = "/run/host/credentials/${supportAgentInstance.name}.secrets.env";

            DynamicUser = true;

            Restart = "on-failure";
            RestartSec = "5s";
            # Running turns get SUPPORT_AGENT_SHUTDOWN_GRACE_SECS (60 by default) to finish
            TimeoutStopSec = "90s";

            ExecStart = lib.getExe inputs.support-agent.packages.${system}.default;
        };
    };
}
