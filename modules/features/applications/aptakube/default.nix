{
  flake.features.aptakube = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        licenseDirectory = "${config.home.homeDirectory}/Library/Application Support/com.aptakube.Aptakube";
        setupLicense = pkgs.writeShellApplication {
          name = "setup-aptakube-license";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.jq
          ];
          text = builtins.readFile ./setup-license.sh;
        };
      in
      # Skipped on Linux until the license path there is known.
      lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        home.packages = [ pkgs.unstable.aptakube ];

        sops.secrets.aptakube-license-key = {
          key = "aptakube_license_key";
          mode = "0400";
        };

        home.activation.setupAptakubeLicense = lib.hm.dag.entryAfter [ "sops-nix" ] ''
          run ${lib.getExe setupLicense} \
            ${lib.escapeShellArg config.sops.secrets.aptakube-license-key.path} \
            ${lib.escapeShellArg licenseDirectory}
        '';
      };
  };
}
