{
  flake.features.tailscale = {
    darwin = {
      services.tailscale.enable = true;
    };
    nixos = {
      services.tailscale.enable = true;
    };
  };
}
