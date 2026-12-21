{ inputs, self, ... }:
{
  flake-file.inputs = {
    homebrew-acli = {
      url = "github:atlassian/homebrew-acli";
      flake = false;
    };
    homebrew-databricks = {
      url = "github:databricks/homebrew-tap";
      flake = false;
    };
  };

  flake.darwinConfigurations.atlassian = self.lib.mkDarwinHost "atlassian" {
    system = "aarch64-darwin";
    username = "hcox";
    configDir = "/Users/hcox/Documents/Personal/dotfiles";
    usesCyberark = true;
    features = [
      self.profiles.workstation
      # 1Password is not allowed on the work machine.
      self.features.secretive
      {
        # Enable sudo Touch ID.
        darwin = {
          security.pam.services.sudo_local.enable = true;
          security.pam.services.sudo_local.reattach = true;
          security.pam.services.sudo_local.touchIdAuth = true;
        };
      }
      {
        # Host-specific apps
        darwin = {
          nix-homebrew = {
            taps = {
              "atlassian/homebrew-acli" = inputs.homebrew-acli;
              "databricks/homebrew-tap" = inputs.homebrew-databricks;
            };
            trust.formulae = [
              "atlassian/acli/acli"
              "databricks/tap/databricks"
            ];
          };
          homebrew.brews = [
            "acli"
            "databricks/tap/databricks"
          ];
          homebrew.masApps = {
            "MeetingBar" = 1532419400;
            "Okta Verify" = 490179405;
          };
        };
        homeManager.dotfiles.browsers.chromium.enable = false;
        homeManager.dotfiles.browsers.firefox.configure = false;
      }
      {
        # Leave Velja's browser prompt list unmanaged on this host.
        darwin = { lib, ... }: {
          system.defaults.CustomUserPreferences."com.sindresorhus.Velja" = lib.mkForce { };
        };

        homeManager = { config, ... }: {
          home.sessionPath = [
            "/opt/atlassian/bin"
            "${config.home.homeDirectory}/.orbit/bin"
          ];
        };
      }
      {
        # DX AI Code Metrics (aicodemetricsd): verify pushes using local
        # remote-tracking refs instead of polling `git ls-remote` over SSH,
        # which triggers a Secretive signing request every ~15s for local
        # branches that haven't been pushed yet. Credentials come from managed
        # preferences, so the daemon never needs to write this file.
        homeManager.home.file.".aicodemetrics/config.json".text = builtins.toJSON {
          push_verification = "local";
        };
      }
      {
        # Build envsubst from Go source instead of using the binary cache.
        homeManager = { pkgs, ... }: {
          dotfiles.envsubst.package = pkgs.envsubst.overrideAttrs {
            allowSubstitutes = false;
            preferLocalBuild = true;
          };
        };
      }
      {
        # KITT kubeconfig handling
        homeManager =
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            kittExternalKubeconfig = "${config.home.homeDirectory}/.kube/kitt/external/config";
          in
          {
            dotfiles.kube.k3d.package = inputs.wrappers.lib.wrapPackage {
              inherit pkgs;
              package = pkgs.unstable.k3d;
              runtimeInputs = [ pkgs.coreutils ];
              preHook = ''
                case "''${KUBECONFIG-}" in
                  "" | "$HOME/.kube/kitt/context-pool/"*)
                    mkdir -p "$HOME/.kube/kitt/external"
                    export KUBECONFIG="$HOME/.kube/kitt/external/config"
                    ;;
                esac
              '';
            };

            home.file.".kube/config".source = config.lib.file.mkOutOfStoreSymlink kittExternalKubeconfig;

            programs.zsh.initContent = lib.mkAfter ''
              export KUBECONFIG="$(atlas kitt context:create --pid=$$)"
            '';
          };
      }
      {
        # Devenv SSH config handling
        homeManager = { config, lib, ... }: {
          # Atlassian's endpoint rules block Nix from writing anything in
          # ~/.ssh, so print a command to sync the generated config manually.
          home.file.".ssh/config".enable = false;
          home.activation.createSshSocketDirectory = lib.mkForce (lib.hm.dag.entryAfter [ "writeBoundary" ] "");
          home.activation.printSshConfigSync =
            lib.hm.dag.entryAfter [ "linkGeneration" "writeBoundary" ] ''
              noteEcho "To sync the Nix-generated SSH config, run:"
              echo "  cp ${config.home.file.".ssh/config".source} ~/.ssh/config"
            '';

          programs.ssh = {
            includes = lib.mkBefore [
              "dns_host_config"
              "dev_env_config"
            ];

            settings = {
              "devenv" = {
                IdentitiesOnly = "yes";
              };
            };
          };
        };
      }
    ];
  };
}
