{
  # Set SUDO_NO_TOUCHID=1 in a shell to make sudo ask for the password in the
  # terminal instead of using Touch ID, e.g. when driving the machine remotely.
  flake.features.sudo-password-prompt.darwin =
    { pkgs, ... }:
    let
      askpass = pkgs.writeShellScript "sudo-tty-askpass" ''
        exec </dev/tty
        old=$(stty -g)
        trap 'stty "$old"' EXIT INT TERM
        printf '%s' "''${1:-Password: }" >/dev/tty
        stty -echo
        IFS= read -r password
        printf '\n' >/dev/tty
        printf '%s\n' "$password"
      '';
    in
    {
      # Same as /etc/pam.d/sudo, minus the sudo_local include that holds pam_tid.
      environment.etc."pam.d/sudo-password".text = ''
        auth       sufficient     pam_smartcard.so
        auth       required       pam_opendirectory.so
        account    required       pam_permit.so
        password   required       pam_deny.so
        session    required       pam_permit.so
      '';

      # `sudo -A` authenticates against the password-only policy above.
      security.sudo.extraConfig = ''
        Defaults pam_askpass_service=sudo-password
      '';

      # Shadows /usr/bin/sudo on PATH so scripts (e.g. `just switch`) honour
      # SUDO_NO_TOUCHID too, not only sudo typed at the prompt.
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "sudo" ''
          if [ -n "''${SUDO_NO_TOUCHID-}" ]; then
            SUDO_ASKPASS=${askpass} exec /usr/bin/sudo -A "$@"
          fi
          exec /usr/bin/sudo "$@"
        '')
      ];
    };
}
