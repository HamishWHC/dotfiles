{
  flake.features.talosctl.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.callPackage ./_package.nix { })
      ];
    };
}
