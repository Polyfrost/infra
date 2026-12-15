# Requires the sops secrets support-agent/{token,anthropic_keys}
{
    custom.services.support-agent.instances."support-agent" = {
        # Off until plus prod has the support system (not in v1.18.0) and the secrets are in sops
        enable = false;

        environment = {
            SUPPORT_AGENT_BACKEND_URL = "https://plus.polyfrost.org";
        };
    };
}
