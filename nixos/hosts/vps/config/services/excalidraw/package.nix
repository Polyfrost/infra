{
    lib,
    stdenvNoCC,
    fetchFromGitHub,
    fetchPnpmDeps,
    pnpm_11,
    pnpmConfigHook,
    nodejs,
    origin,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "excalidraw";
    # The last tagged release is far behind what excalidraw.com and the official Docker image run
    version = "0-unstable-2026-12-22";

    src = fetchFromGitHub {
        owner = "excalidraw";
        repo = "excalidraw";
        rev = "c2afe49b0c37eef1983e65fc6a4a15d873a1fd0c";
        hash = "sha256-wtSk0YOJDWXokc2yHwE8gaX/SfcgQLawW6kopa+29wo=";
    };

    patches = [ ./self-host.patch ];
    postPatch = "cp ${./firebaseSDK.ts} excalidraw-app/data/firebaseSDK.ts";

    pnpmDeps = fetchPnpmDeps {
        inherit (finalAttrs) pname version src;
        pnpm = pnpm_11;
        fetcherVersion = 4;
        hash = "sha256-BuJd8mjuL1qZwcFA6I/Y1F21w9vPMqXAFtWqy+cFAYM=";
    };

    nativeBuildInputs = [
        nodejs
        pnpm_11
        pnpmConfigHook
    ];

    # Take precedence over .env.production
    env = {
        VITE_APP_WS_SERVER_URL = origin;
        VITE_APP_BACKEND_V2_GET_URL = "${origin}/storage/shareLinks/";
        VITE_APP_BACKEND_V2_POST_URL = "${origin}/storage/shareLinks/";
        VITE_APP_FIREBASE_CONFIG = "{}";
    };

    buildPhase = ''
        runHook preBuild
        pnpm build:app:docker
        runHook postBuild
    '';

    # Without the service worker, which would serve the app from its cache once the session has expired, so that
    # the sign-in page never shows
    installPhase = ''
        runHook preInstall
        cp -r excalidraw-app/build $out
        rm $out/sw.js
        runHook postInstall
    '';
})
