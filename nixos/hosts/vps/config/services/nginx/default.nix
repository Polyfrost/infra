{
    custom.services.nginx.config =
        {
            lib,
            ips,
            inputs,
            system,
            errorLocation,
            useCertificate,
            ...
        }:
        let
            # `logger` ends up in the access logs, to tell the virtual hosts apart
            mkHost =
                cert: logger: locations:
                useCertificate cert
                // {
                    forceSSL = true;
                    extraConfig = ''
                        set $access_logger http.log.access.${logger};
                        set $polyfrost_handler "";
                    '';
                    locations = errorLocation // locations;
                };
            org = mkHost "polyfrost.org";
            cc = mkHost "polyfrost.cc";

            proxy = upstream: { proxyPass = "http://${upstream}"; };
            redesign = proxy "website-redesign" // {
                extraConfig = "set $polyfrost_handler website-redesign;";
            };

            plus = proxy "plus" // {
                # Don't cut off idle websockets
                extraConfig = ''
                    proxy_read_timeout 1d;
                    proxy_send_timeout 1d;
                '';
            };

            # Many API services are run on the same domain, so handle them individually
            api = {
                # Block external metrics requests for a little extra security
                "~* ^/ursa/_meta/metrics/?$".extraConfig = ''
                    set $polyfrost_handler ursa-minor;
                    add_header X-Robots-Tag noindex always;
                    default_type text/plain;
                    return 401 "Unauthorized";
                '';
                # Handle ursa requests based on mod user agent
                "/ursa/".extraConfig = ''
                    set $polyfrost_handler ursa-minor;
                    add_header X-Robots-Tag noindex always;
                    default_type text/plain;

                    # Give a generic 404 to requests that don't looks like allowed mods
                    if ($ursa_upstream = "") {
                        return 404 "Not Found";
                    }

                    rewrite ^/ursa(/.*)$ $1 break;
                    proxy_pass http://$ursa_upstream;
                '';
                # Proxy everything else to the new backend
                "/" = proxy "backend" // {
                    extraConfig = ''
                        set $polyfrost_handler backend;
                        add_header X-Robots-Tag noindex always;
                        proxy_http_version 2;
                    '';
                };
            };

            # max_fails: keep trying upstreams even if they just failed. Names resolve to both the IPv4 and
            # IPv6 address, between which connections are balanced
            mkUpstream = server: {
                servers.${server}.max_fails = 0;
                extraConfig = "keepalive 64;";
            };
        in
        {
            services.nginx = {
                commonHttpConfig = ''
                    map $http_user_agent $ursa_upstream {
                        default "";
                        "~^Hytils-Reborn/" ursa-minor-hytils;
                        "~^Dsm/" ursa-minor-dsm;
                        "~^Partly-Sane-Skies/" ursa-minor-pss;
                    }

                    # New websockets across all clients (the key is constant)
                    limit_req_zone $server_name zone=plus_websocket:1m rate=250r/s;
                    # Plus API requests from game clients (normal peak ~540/s overall). Without it, a mass reconnect
                    # saturates plus's 30-connection DB pool and websocket setup stalls into a 45s reconnect loop
                    # (2026-12-17 outage). Browsers (admin dashboard), the store and integrations like EOS get an
                    # empty key, which limit_req skips
                    map $http_user_agent $plus_api_limit_key {
                        default "";
                        "~^(PolyPlus|OneClient)" $server_name;
                    }
                    limit_req_zone $plus_api_limit_key zone=plus_game_api:1m rate=700r/s;

                    # Send all access logs over the bridge to vector for processing
                    log_format access_json escape=json '{"msg":"handled request","logger":"$access_logger","ts":$msec,'
                        '"duration":$request_time,"status":$status,"size":$body_bytes_sent,"bytes_read":$request_length,'
                        '"polyfrost_handler":"$polyfrost_handler","request":{"client_ip":"$remote_addr",'
                        '"remote_ip":"$realip_remote_addr","host":"$host","method":"$request_method",'
                        '"proto":"$server_protocol","uri":"$request_uri","headers":{"User-Agent":["$http_user_agent"],'
                        '"Referer":["$http_referer"],"Cf-Ipcountry":["$http_cf_ipcountry"]}}}';
                    access_log syslog:server=[${ips.v6.containers.vector}]:9000,tag=nginx,nohostname access_json;
                '';

                upstreams =
                    lib.genAttrs [
                        "plus"
                        "backend"
                        "website"
                        "website-redesign"
                        "plus-website"
                        "reposilite"
                        "monitoring"
                        "ursa-minor-hytils"
                        "ursa-minor-dsm"
                        "ursa-minor-pss"
                        "polyhelper-v2"
                        "excalidraw"
                    ] (name: mkUpstream "${name}.containers:8080")
                    // {
                        hydra = mkUpstream "host.containers:3000";
                    };

                virtualHosts = {
                    # Handle the old polyfrost.cc domain
                    "polyfrost.cc" = cc "index-cc" { "/".return = "301 https://polyfrost.org$request_uri"; };
                    # Respond to API requests directly to prevent issues with clients not following redirects
                    "api.polyfrost.cc" = cc "wildcard-cc" api;
                    # Redirect everything else to the .org equivalent
                    "~^(?<sub>[^.]+)\\.polyfrost\\.cc$" = cc "wildcard-cc" {
                        "/".return = "301 https://$sub.polyfrost.org$request_uri";
                    };

                    # Handle the canonical polyfrost.org domain
                    "polyfrost.org" =
                        org "index" (
                            {
                                "= /ads.txt".alias = "${../../../../../modules/services/nginx/ads.txt}";

                                # Both builds ship these, so the main site keeps them (see also the exact paths below)
                                "~ ^/android-chrome-[^/]*\\.png$" = proxy "website" // {
                                    priority = 1000;
                                };
                                # Anchored to a single path segment so it can't shadow the main site's /media/**.png
                                "~ ^/[^/]+\\.(png|webp|webmanifest)$" = redesign // {
                                    priority = 1100;
                                };

                                "/" = proxy "website";
                            }
                            // lib.genAttrs [
                                "= /favicon.ico"
                                "= /favicon.svg"
                                "= /apple-touch-icon.png"
                                "= /site.webmanifest"
                                "= /safari-pinned-tab.svg"
                                "= /robots.txt"
                            ] (_: proxy "website")
                            // lib.genAttrs [
                                "= /projects/oneclient"
                                "= /projects/oneclient/"
                                "= /projects/oneclient/prism"
                                "= /projects/oneclient/prism/"
                                "^~ /assets/"
                                "^~ /_serverFn/"
                                "^~ /reviewers/"
                            ] (_: redesign)
                        )
                        // {
                            serverAliases = [ "www.polyfrost.org" ];
                        };

                    "api.polyfrost.org" = org "wildcard" api;
                    "grafana.polyfrost.org" = org "wildcard" { "/" = proxy "monitoring"; };
                    "repo.polyfrost.org" = org "wildcard" {
                        "/" = proxy "reposilite" // {
                            extraConfig = ''
                                gzip off;
                                add_header Cache-Control "no-transform" always;
                            '';
                        };
                    };
                    "plus.polyfrost.org" = org "wildcard" {
                        "/" = plus // {
                            extraConfig = plus.extraConfig + ''
                                limit_req zone=plus_game_api burst=350 nodelay;
                                limit_req_log_level info;
                            '';
                        };
                        # Refusing with a 503 before the upgrade makes clients back off, so a mass reconnect
                        # can't overload plus
                        "= /websocket" = plus // {
                            extraConfig = plus.extraConfig + ''
                                limit_req zone=plus_websocket burst=100 nodelay;
                                limit_req_log_level info;
                            '';
                        };
                    };
                    "plus-admin.polyfrost.org" = org "wildcard" {
                        "/".root = "${inputs.plus-admin-dashboard.packages.${system}.default}/share";
                    };
                    "store.polyfrost.org" = org "wildcard" { "/" = proxy "plus-website"; };
                    "support.polyfrost.org" = org "wildcard" {
                        # Matches web.maxUploadMB in ../polyhelper-v2
                        "/" = proxy "polyhelper-v2" // {
                            extraConfig = "client_max_body_size 100m;";
                        };
                    };
                    # Excalidraw, for anyone who can sign in to the admin dashboard. Signing in here gets a separate
                    # dashboard session, in a cookie of this domain that only plus is ever sent
                    "draw.polyfrost.org" =
                        let
                            # Only the listed headers are passed on, so no other kind of plus token is accepted
                            plusRequest = ''
                                proxy_pass_request_headers off;
                                proxy_set_header Host plus.polyfrost.org;
                                proxy_set_header Origin https://plus-admin.polyfrost.org;
                                proxy_set_header X-Real-IP $remote_addr;
                            '';
                        in
                        org "wildcard" {
                            "/" = proxy "excalidraw" // {
                                extraConfig = ''
                                    auth_request /.auth;
                                    # Not a redirect, to keep the room in the URL's hash
                                    error_page 401 403 /.login.html;

                                    proxy_set_header Host $host;
                                    proxy_set_header Upgrade $http_upgrade;
                                    proxy_set_header Connection $upstream_connection;
                                    proxy_set_header Cookie "";
                                    # Don't cut off idle websockets
                                    proxy_read_timeout 1d;
                                    proxy_send_timeout 1d;
                                '';
                            };
                            # Needs MANAGE_STORE in a dashboard session, which only plus' Developer role and admins have.
                            # Giving that permission to another role lets it in here too
                            "= /.auth" = {
                                proxyPass = "http://plus/v1/admin/premium/plans";
                                extraConfig = ''
                                    internal;
                                    proxy_method GET;
                                    proxy_pass_request_body off;
                                    ${plusRequest}
                                    proxy_set_header Content-Length "";
                                    proxy_set_header Cookie $http_cookie;
                                '';
                            };
                            "= /.login.html" = {
                                alias = "${../excalidraw/login.html}";
                                extraConfig = ''
                                    internal;
                                    add_header Cache-Control no-store always;
                                '';
                            };
                            "= /login" = {
                                proxyPass = "http://plus/v1/dashboard/login";
                                extraConfig = ''
                                    # Plus checks this itself, but the origin it gets is replaced below
                                    if ($http_origin != "https://draw.polyfrost.org") {
                                        return 403;
                                    }
                                    ${plusRequest}
                                    proxy_set_header Content-Type $http_content_type;
                                    # Strict would ask to sign in again on every link opened from another site
                                    proxy_cookie_flags __Host-plus_session samesite=lax;
                                '';
                            };
                        };
                    "hydra.polyfrost.org" = org "wildcard" { "/" = proxy "hydra"; };

                    # Handle all unmatched requests as a 404
                    "*.polyfrost.org" = org "wildcard" { "/".return = "404"; };
                };
            };
        };
}
