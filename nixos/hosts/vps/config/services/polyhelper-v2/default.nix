# PolyHelper v2 (https://github.com/Kathund/PolyHelper), runs next to the v1 bot in ../polyhelper
#
# The bot rewrites its own config.json (config migrations, auto-created channels) and exits to
# restart, so the config lives on disk rather than in sops. Before the first start, place a
# filled out copy of the upstream config.example.json (and an existing data/db.sqlite3, if any) in
# /var/lib/containers-persistent/polyhelper-v2/.
{
    custom.nixos-containers.containers.polyhelper-v2 = {
        config = ./container.nix;

        persistentDirs.polyhelper-v2 = "/var/lib/private/polyhelper-v2";
    };

    # Back up its sqlite database & logs together with the v1 bot
    services.restic.backups.polyhelper.paths = [ "/var/lib/containers-persistent/polyhelper-v2/data" ];
}
