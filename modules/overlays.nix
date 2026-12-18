{ self, inputs, ... }:
{
  # Flake-parts' default perSystem pkgs has no overlays; add unstable for custom packages.
  perSystem =
    { system, ... }:
    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [ self.overlays.unstable ];
      };
    };

  flake.overlays.unstable = final: prev: {
    unstable = import inputs.nixpkgs-unstable {
      system = prev.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };

  flake.overlays.custom =
    final: _prev:
    let
      system = final.stdenv.hostPlatform.system;
    in
    {
      custom = self.packages.${system} or (throw "custom packages are not defined for ${system}");
    };
}
