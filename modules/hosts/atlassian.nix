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
      }
      {
        # Velja browser list, including the work Chrome profiles.
        darwin = { lib, ... }: {
          system.defaults.CustomUserPreferences."com.sindresorhus.Velja".preferredBrowsers = lib.mkForce [
            "browserProfile:com.google.Chrome|Default"
            "browserProfile:com.google.Chrome|Profile 1"
            "browser:org.mozilla.firefox"
            "browser:com.apple.Safari"
            "privateBrowser:com.google.Chrome"
            "privateBrowser:org.mozilla.firefox"
          ];
        };

        homeManager = { config, ... }: {
          home.sessionPath = [
            "/opt/atlassian/bin"
            "${config.home.homeDirectory}/.orbit/bin"
          ];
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
        homeManager = { lib, ... }: {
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
