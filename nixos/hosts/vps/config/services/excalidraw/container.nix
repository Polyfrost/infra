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
    systemd.services.nginx = {
        serviceConfig.ReadWritePaths = [ "/var/lib/excalidraw" ];
        # Opens the shared board when the address has no hash, so any other hash (like #local) gives a private canvas.
        # Made here because the board's key can't be in this public repository. Losing the file loses the board
        preStart = ''
            board=/var/lib/excalidraw/board.js
            if [ ! -s "$board" ]; then
                random() { head -c 16 /dev/urandom | base64 | tr '+/' '-_' | tr -d '='; }
                echo "if (!location.hash) history.replaceState(null, \"\", \"#room=$(random),$(random)\");" > "$board.new"
                mv "$board.new" "$board"
            fi
        '';
    };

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

                "= /board.js" = {
                    alias = "/var/lib/excalidraw/board.js";
                    extraConfig = "add_header Cache-Control no-store;";
                };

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

    # Backups
    systemd.services.restic-backups-excalidraw.serviceConfig.LoadCredential = [
        "password:backups.passwords.restic.forgejo"
        "ssh_private_key:backups.sftp.private_key"
        "ssh_known_hosts:backups.sftp.known_hosts"
        "repository:restic.repository"
    ];
    services.restic.backups.excalidraw =
        let
            credentialsDir = "/run/credentials/restic-backups-excalidraw.service";
        in
        {
            initialize = true;
            createWrapper = false; # Broken due to systemd credentials
            passwordFile = "%d/password";
            repositoryFile = "${credentialsDir}/repository";

            extraOptions =
                let
                    sftpArgs = [
                        "-i ${credentialsDir}/ssh_private_key"
                        "-o UserKnownHostsFile=${credentialsDir}/ssh_known_hosts"
                    ];
                in
                [ "sftp.args='${builtins.concatStringsSep " " sftpArgs}'" ];

            paths = [ "/var/lib/excalidraw" ];

            timerConfig = {
                OnCalendar = "daily";
                Persistent = true;
                RandomizedDelaySec = "10m";
            };

            # Keep all snapshots in the last week, and one every week for a month
            pruneOpts = [
                "--keep-daily 7"
                "--keep-weekly 4"
            ];
        };
}
