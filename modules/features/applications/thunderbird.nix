{
  flake.features.thunderbird.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      secret = name: config.sops.placeholder."emails/${name}";

      # Addresses must contain an @, which sops placeholders don't, so accounts
      # get these stand-ins and the rendered user.js swaps in the secrets.
      addresses = {
        "personal@thunderbird.invalid" = secret "personal/address";
        "unsw@thunderbird.invalid" = secret "unsw/address";
      };

      userJs =
        if pkgs.stdenv.hostPlatform.isDarwin then
          "Library/Thunderbird/Profiles/personal/user.js"
        else
          ".thunderbird/personal/user.js";

      locked = value: {
        Value = value;
        Status = "locked";
      };
    in
    {
      sops.secrets = lib.genAttrs [
        "emails/personal/address"
        "emails/personal/realName"
        "emails/unsw/address"
        "emails/unsw/userName"
        "emails/unsw/realName"
      ] (_: { });

      # The generated user.js holds sops placeholders, so it is rendered as a
      # template and linked in place of the store copy.
      sops.templates."thunderbird-user.js".content =
        builtins.replaceStrings (builtins.attrNames addresses) (builtins.attrValues addresses)
          config.home.file.${userJs}.text;
      home.file.${userJs}.source = lib.mkForce (
        config.lib.file.mkOutOfStoreSymlink config.sops.templates."thunderbird-user.js".path
      );

      # Thunderbird asks for each sign-in once and keeps the OAuth tokens in its
      # own password store, so its password manager must stay enabled.
      accounts.email.accounts = {
        Personal = {
          primary = true;
          flavor = "fastmail.com";
          address = "personal@thunderbird.invalid";
          realName = secret "personal/realName";
          imap.authentication = "xoauth2";
          smtp.authentication = "xoauth2";
          thunderbird.enable = true;
        };

        UNSW = {
          # IMAP/SMTP with Microsoft OAuth, which the flavor selects by default.
          flavor = "outlook.office365.com";
          address = "unsw@thunderbird.invalid";
          userName = secret "unsw/userName";
          realName = secret "unsw/realName";
          thunderbird.enable = true;
        };
      };

      programs.thunderbird = {
        enable = true;
        # Prebuilt on macOS, like Firefox, to avoid a long source build.
        package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.thunderbird-bin else pkgs.thunderbird;

        # Settings that must not be changed from the UI.
        policies = {
          # Updates come from Nix.
          DisableAppUpdate = true;
          DisableUpdateSettings = true;

          DisableTelemetry = true;
          DisableDataCollectionSettings = true;
          DisableExperimentalFeatures = true;

          # Donation appeals, surveys and the Thundermail sign-up prompts.
          InAppNotification.Disabled = true;
          DisableCommunity = true;

          Preferences = {
            "mail.shell.checkDefaultClient" = locked false;
            # Don't load remote content in messages, which is used for tracking.
            "mailnews.message_display.disable_remote_image" = locked true;
          };
        };

        # Preferences reapplied on each launch but changeable in the UI until then.
        profiles.personal = {
          isDefault = true;
          settings = { };
        };
      };
    };
}
