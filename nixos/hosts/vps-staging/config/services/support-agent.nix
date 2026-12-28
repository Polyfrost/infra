# Requires the sops secrets support-agent-staging/{token,anthropic_keys}
# and personas.json + loop-examples.jsonl in /var/lib/containers-persistent/support-agent-staging-personas
{
    sops.secrets."support-agent-staging/anthropic_keys" = {
        sopsFile = ../../../common/claude-keys.yaml;
        key = "anthropic_keys";
    };

    custom.services.support-agent.instances."support-agent-staging" = {
        flakeInput = "support-agent-staging";

        environment = {
            SUPPORT_AGENT_BACKEND_URL = "https://plus-staging.polyfrost.org";
            SUPPORT_AGENT_PERSONAS = "/var/lib/support-agent-personas/personas.json";
        };
    };
}
