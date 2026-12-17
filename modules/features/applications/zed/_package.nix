# Zed's official macOS release, unmodified so that Zed Industries' code
# signature stays intact. nixpkgs' zed-editor is built from source and is only
# ad-hoc signed.
{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

let
  # Zed Industries, Inc. Apple Developer team ID.
  teamId = "MQ55VZLNZQ";
  sources = {
    aarch64-darwin = {
      arch = "aarch64";
      hash = "sha256-XYBJfQRqgCubn0GKNaP/b/Mcy2kby7pDKKjwFo5iaTg=";
    };
    x86_64-darwin = {
      arch = "x86_64";
      hash = "sha256-QfmTpwL2St6dF/cX+qfqmIi5WG1dNfSTg0k3yIkBdpU=";
    };
  };
  source =
    sources.${stdenvNoCC.hostPlatform.system}
      or (throw "zed-editor-bin is not available for ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "zed-editor-bin";
  version = "1.33.0";

  src = fetchurl {
    url = "https://github.com/zed-industries/zed/releases/download/v${finalAttrs.version}/Zed-${source.arch}.dmg";
    inherit (source) hash;
  };

  sourceRoot = ".";
  nativeBuildInputs = [ _7zz ];
  unpackPhase = ''
    runHook preUnpack
    7zz -snld x "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications"
    cp -R Zed.app "$out/Applications/"
    runHook postInstall
  '';

  # Any fixup (stripping, patching, rewriting shebangs) would break the signature.
  dontFixup = true;

  # Uses the host's codesign, so this needs the Darwin build sandbox disabled
  # (the default). The build fails rather than skipping the check otherwise.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    /usr/bin/codesign --verify --deep --strict --verbose=2 \
      -R='identifier "dev.zed.Zed" and anchor apple generic and certificate leaf[subject.OU] = "${teamId}"' \
      "$out/Applications/Zed.app"
    runHook postInstallCheck
  '';

  meta = {
    description = "High-performance, multiplayer code editor (official signed release)";
    homepage = "https://zed.dev";
    changelog = "https://github.com/zed-industries/zed/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    platforms = lib.attrNames sources;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
