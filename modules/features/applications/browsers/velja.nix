{
  flake.features.velja.darwin =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.velja;
      # Lowest priority first, then by identifier so ties are stable.
      ordered = lib.sort (
        a: b:
        if cfg.preferredBrowsers.${a} == cfg.preferredBrowsers.${b} then
          a < b
        else
          cfg.preferredBrowsers.${a} < cfg.preferredBrowsers.${b}
      ) (lib.attrNames cfg.preferredBrowsers);
    in
    {
      options.dotfiles.velja.preferredBrowsers = lib.mkOption {
        type = lib.types.attrsOf lib.types.int;
        default = { };
        description = ''
          Velja browser identifiers (from its preferredBrowsers array) mapped to
          their priority in the prompt list, lowest first.
        '';
      };

      config = {
        homebrew.masApps."Velja" = 1607635845;

        dotfiles.velja.preferredBrowsers."browser:com.apple.Safari" = 30;

        # The user's current default browser, rules and profiles remain local.
        system.defaults.CustomUserPreferences."com.sindresorhus.Velja".preferredBrowsers = ordered;
      };
    };
}
