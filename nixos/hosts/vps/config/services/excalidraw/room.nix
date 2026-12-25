{
    lib,
    stdenv,
    fetchFromGitHub,
    fetchYarnDeps,
    yarnConfigHook,
    yarnBuildHook,
    nodejs,
    makeWrapper,
}:
stdenv.mkDerivation (finalAttrs: {
    pname = "excalidraw-room";
    version = "0-unstable-2023-12-15";

    src = fetchFromGitHub {
        owner = "excalidraw";
        repo = "excalidraw-room";
        rev = "03ff435860b508d7cd9e005cfc90f7977ae2a593";
        hash = "sha256-/5Shgs1bgiTTna4mUpCPrRXPWg1XXP8Ds/NVHEerX8Y=";
    };

    yarnOfflineCache = fetchYarnDeps {
        yarnLock = "${finalAttrs.src}/yarn.lock";
        hash = "sha256-zbJQMsvDjh6543rKtnRm3S41Q9Zcgh1nDut4xJRnmSE=";
    };

    nativeBuildInputs = [
        yarnConfigHook
        yarnBuildHook
        nodejs
        makeWrapper
    ];

    installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/excalidraw-room
        cp -r dist node_modules package.json $out/lib/excalidraw-room
        makeWrapper ${lib.getExe nodejs} $out/bin/excalidraw-room \
            --add-flags $out/lib/excalidraw-room/dist/index.js
        runHook postInstall
    '';

    # Only slow here: nothing in node_modules is native or run directly
    dontStrip = true;
    dontPatchShebangs = true;

    meta.mainProgram = "excalidraw-room";
})
