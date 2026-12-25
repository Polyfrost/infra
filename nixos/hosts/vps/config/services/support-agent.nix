# Requires the sops secrets support-agent/{token,anthropic_keys}
# and personas.json + loop-examples.jsonl in /var/lib/containers-persistent/support-agent-personas
{
    custom.services.support-agent.instances."support-agent" = {
        flakeInput = "support-agent";

        environment = {
            SUPPORT_AGENT_BACKEND_URL = "https://plus.polyfrost.org";
            SUPPORT_AGENT_PERSONAS = "/var/lib/support-agent-personas/personas.json";
        };
    };
}
