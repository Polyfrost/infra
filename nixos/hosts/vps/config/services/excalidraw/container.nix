# Only reachable through the reverse proxy, which does the sign-in (see draw.polyfrost.org in ../nginx)
{ lib, pkgs, ... }:
let
    room = pkgs.callPackage ./room.nix { };
in
{
    systemd.services.excalidraw-room = {
        wantedBy = [ "multi-user.target" ];
        environment.PORT = "3002";
        serviceConfig = {
            DynamicUser = true;
            Restart = "on-failure";
            RestartSec = "5s";
            ExecStart = lib.getExe room;
        };
    };

    systemd.tmpfiles.settings."10-excalidraw"."/var/lib/excalidraw".d = {
        user = "nginx";
        group = "nginx";
        mode = "0700";
    };
    systemd.services.nginx.serviceConfig.ReadWritePaths = [ "/var/lib/excalidraw" ];

    services.nginx = {
        enable = true;

        virtualHosts.excalidraw = {
            listen = [
                {
                    addr = "0.0.0.0";
                    port = 8080;
                }
                {
                    addr = "[::]";
                    port = 8080;
                }
            ];
            root = pkgs.callPackage ./package.nix { origin = "https://draw.polyfrost.org"; };

            locations = {
                "/".tryFiles = "$uri $uri/ =404";
                # Always ask again, so that the sign-in page shows once the session has expired
                "= /index.html".extraConfig = "add_header Cache-Control no-cache;";

                "/socket.io/" = {
                    proxyPass = "http://127.0.0.1:3002";
                    proxyWebsockets = true;
                    extraConfig = "proxy_read_timeout 1d;";
                };

                "/storage/".return = "404";
                "~ ^/storage/((scenes|shareLinks|files/rooms/[\\w-]+|files/shareLinks/[\\w-]+)/[\\w-]+)$" = {
                    alias = "/var/lib/excalidraw/$1";
                    extraConfig = ''
                        dav_methods PUT;
                        create_full_put_path on;
                        client_body_temp_path /var/lib/excalidraw/.tmp;
                        client_max_body_size 50m;

                        # Never let the browser treat something uploaded as a page
                        types { }
                        default_type application/octet-stream;
                        add_header X-Content-Type-Options nosniff;
                        add_header Cache-Control no-store;
                    '';
                };
            };
        };
    };
}
