{
    lib,
    pkgs,
    inputs,
    system,
    ...
}:
let
    polyhelper = inputs.polyhelper.packages.${system}.default;
in
{
    systemd.services.polyhelper = {
        wantedBy = [ "multi-user.target" ];

        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];

        serviceConfig = {
            # The bot works relative to its working directory: config.json, data/, and the links to
            # its code that the package's wrapper creates there
            ExecStart = lib.getExe polyhelper;
            WorkingDirectory = "%S/polyhelper-v2";

            DynamicUser = true;
            StateDirectory = "polyhelper-v2";
            ExecStartPre = [
                # Merge the settings from the host over the bot's own config (or the example on first start)
                "+${pkgs.writeShellScript "polyhelper-v2-config" ''
                    set -euo pipefail
                    umask 077
                    cfg="$STATE_DIRECTORY/config.json"
                    base="$cfg"
                    [ -e "$cfg" ] || base=${polyhelper}/share/polyhelper/config.example.json
                    ${lib.getExe pkgs.jq} -s '.[0] * .[1]' "$base" /run/host/credentials/polyhelper-v2.config.json > "$cfg.tmp"
                    mv "$cfg.tmp" "$cfg"
                ''}"
                # Files placed by hand (or above) are owned by root, so hand everything to the service's user.
                # With DynamicUser, %S/polyhelper-v2 is a symlink to %S/private/polyhelper-v2, which chown -R
                # won't enter, so target the real dir. Its symlinks into the store are left alone (-R implies -P)
                "+${lib.getExe' pkgs.coreutils "chown"} -R --reference=%S/polyhelper-v2 %S/private/polyhelper-v2"
            ];

            # Also covers the bot exiting with 1 after migrating its config, which it expects to restart it
            Restart = "on-failure";
            RestartSec = "5s";
        };
    };
}
