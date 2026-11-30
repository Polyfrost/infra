{ config, lib, ... }:
let
    cfg = config.custom.certificates;
in
{
    options.custom.certificates = lib.mkOption {
        description = ''
            Certificates to issue on the host using DNS challenges, so this works regardless of what's serving the
            domains. The name is the main domain, and the value the additional ones.
        '';
        default = { };
        type = lib.types.attrsOf (lib.types.listOf lib.types.str);
    };

    config = lib.mkIf (cfg != { }) {
        security.acme = {
            acceptTerms = true;
            defaults = {
                email = "ty@myriation.xyz";
                dnsProvider = "cloudflare";
                dnsResolver = "1.1.1.1:53";
                credentialFiles.CF_DNS_API_TOKEN_FILE = config.sops.secrets."caddy/cloudflare_api_key".path;
            };
            certs = builtins.mapAttrs (_: extraDomainNames: { inherit extraDomainNames; }) cfg;
        };

        # Fixed, as the files are also read from inside of the reverse proxy container
        users.groups.acme.gid = 2080;
    };
}
