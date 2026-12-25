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
            # The agent keeps its repo clones and mod jars in `repos` and `mods` under the working directory
            CacheDirectory = "support-agent";
            WorkingDirectory = "%C/support-agent";
            # Player-named mod jars are parsed in process, so a hostile one may only take down the agent
            MemoryMax = "1G";

            Restart = "on-failure";
            RestartSec = "5s";
            # Running turns get SUPPORT_AGENT_SHUTDOWN_GRACE_SECS (60 by default) to finish
            TimeoutStopSec = "90s";

            ExecStart = lib.getExe inputs.${supportAgentInstance.flakeInput}.packages.${system}.default;
        };
    };
}
