# Requires the sops secrets support-agent-staging/{token,anthropic_keys}
{
    custom.services.support-agent.instances."support-agent-staging".environment = {
        SUPPORT_AGENT_BACKEND_URL = "https://plus-staging.polyfrost.org";
    };
}
