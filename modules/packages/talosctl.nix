# Upstream's prebuilt talosctl release, pinned to an exact version so it matches
# the Talos version the homelab cluster runs. nixpkgs' talosctl lags behind.
#
# To bump: change `version`, then replace each hash with the SRI form of that
# asset's line in the release's sha256sum.txt, e.g.
#   nix hash convert --hash-algo sha256 --to sri <hex from sha256sum.txt>
{
  perSystem =
    { lib, pkgs, ... }:
    let
      sources = {
        aarch64-darwin = {
          asset = "talosctl-darwin-arm64";
          hash = "sha256-CRKKvcAiEa1G/0Bh/ds15nf4mbActNJ+uIApoKn+iOY=";
        };
        aarch64-linux = {
          asset = "talosctl-linux-arm64";
          hash = "sha256-A597gx2ruWp4EdnnMwqXTpy/Ftbm+BQGpUsaR+wUY5k=";
        };
        x86_64-linux = {
          asset = "talosctl-linux-amd64";
          hash = "sha256-YJ3jTQSE34bt1wx1tnGOXecmDxHKe1XNaLxinY/M2No=";
        };
      };
      inherit (pkgs) stdenvNoCC;
      source =
        sources.${stdenvNoCC.hostPlatform.system}
          or (throw "talosctl is not available for ${stdenvNoCC.hostPlatform.system}");
    in
    {
      packages.talosctl = stdenvNoCC.mkDerivation (finalAttrs: {
        pname = "talosctl-bin";
        version = "1.15.0";

        src = pkgs.fetchurl {
          url = "https://github.com/siderolabs/talos/releases/download/v${finalAttrs.version}/${source.asset}";
          inherit (source) hash;
        };

        dontUnpack = true;
        nativeBuildInputs = [ pkgs.installShellFiles ];

        installPhase = ''
          runHook preInstall
          install -Dm755 "$src" "$out/bin/talosctl"
          runHook postInstall
        '';

        postInstall = lib.optionalString (stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform) ''
          installShellCompletion --cmd talosctl \
            --bash <("$out/bin/talosctl" completion bash) \
            --fish <("$out/bin/talosctl" completion fish) \
            --zsh <("$out/bin/talosctl" completion zsh)
        '';

        # The release binaries are statically linked Go executables.
        dontFixup = true;

        doInstallCheck = true;
        installCheckPhase = ''
          runHook preInstallCheck
          "$out/bin/talosctl" version --client --short | grep -F "v${finalAttrs.version}"
          runHook postInstallCheck
        '';

        meta = {
          description = "CLI for Talos Linux (official release binary)";
          homepage = "https://www.talos.dev";
          changelog = "https://github.com/siderolabs/talos/releases/tag/v${finalAttrs.version}";
          license = lib.licenses.mpl20;
          mainProgram = "talosctl";
          platforms = lib.attrNames sources;
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
        };
      });
    };
}
