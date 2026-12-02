{
    custom.services.nginx.config =
        {
            inputs,
            system,
            errorLocation,
            useCertificate,
            ...
        }:
        let
            mkHost =
                location:
                useCertificate "plus-staging.polyfrost.org"
                // {
                    forceSSL = true;
                    extraConfig = "add_header X-Robots-Tag noindex always;";
                    locations = errorLocation // {
                        "/" = location;
                    };
                };
        in
        {
            services.nginx = {
                commonHttpConfig = "access_log off;";

                upstreams.plus = {
                    servers."plus-staging.containers:8080".max_fails = 0;
                    extraConfig = "keepalive 64;";
                };

                virtualHosts = {
                    "plus-staging.polyfrost.org" = mkHost {
                        proxyPass = "http://plus";
                        # Don't cut off idle websockets
                        extraConfig = "proxy_read_timeout 1d; proxy_send_timeout 1d;";
                    };
                    "plus-admin-staging.polyfrost.org" = mkHost {
                        root = "${inputs.plus-admin-dashboard-staging.packages.${system}.default}/share";
                    };
                    "store-staging.polyfrost.org" = mkHost {
                        proxyPass = "http://plus-website-staging.containers:8080";
                    };
                };
            };
        };
}
