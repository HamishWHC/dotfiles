{ self, ... }: {
  # Devices with this profile are non-work devices so can have some security-problematic applications/options enabled.
  flake.profiles.personal = [
    self.features.one-password
    self.features.tailscale
    self.features.sudo-password-prompt
    self.features.thunderbird
  ];
}
