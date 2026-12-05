{
  config,
  lib,
  pkgs,
  ...
}:
let
  hasGnome = config.custom.gnomeDesktop.enable;
  hasNiri = config.custom.niri.enable;
  hasDesktop = hasNiri || hasGnome;
  hasDevEnv = config.custom.devEnv.enable;
in
{
  options = {
    custom.user.enable = lib.options.mkOption {
      default = true;
      description = "Whether to enable creation and configuration of my user account";
      type = lib.types.bool;
    };
  };

  config = lib.mkIf config.custom.user.enable {
    programs.fish.enable = true;

    users.users.lilly = {
      createHome = true;
      extraGroups = [
        "wheel"
        "networkmanager"
        "dialout"
      ]
      ++ (if config.virtualisation.podman.dockerSocket.enable then [ "podman" ] else [ ])
      ++ (if config.virtualisation.docker.enable then [ "docker" ] else [ ])
      ++ (if config.programs.wireshark.enable then [ "wireshark" ] else [ ])
      ++ (if config.virtualisation.libvirtd.enable then [ "libvirtd" ] else [ ]);
      home = "/home/lilly";
      shell = lib.mkForce pkgs.fish;
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPzGnNKyn6jmVxig4SRnTBfpi6okPU2aOHPwFnAPTxJm ftsell@ftsell.de"
      ];
      hashedPassword = "$y$j9T$x55BKHAikhaUeAPN6GsCa/$uig7LwmWeodvbBKKMmlO7k/UbtU.Za6RuS.QI5O5ag9";
      isNormalUser = true;
    };

    # home-manager and nixos options are equivalent so I use plain nixos for less indirection
    programs.zoxide = {
      enable = true;
      flags = [
        "--cmd=cd"
      ];
    };

    home-manager.users.lilly = {
      home.preferXdgDirectories = true;
      home.sessionSearchVariables = lib.mkIf hasDevEnv {
        PATH = [ "$HOME/.krew/bin" ];
      };
      home.shell.enableFishIntegration = true;
      programs.wezterm.enable = hasGnome;
      programs.wezterm.extraConfig = lib.mkIf hasGnome (builtins.readFile ../dotfiles/lilly/wezterm.lua);
      xdg.mimeApps = lib.mkIf hasDesktop (import ../dotfiles/lilly/mimeapps.nix);
      xdg.configFile = {
        "mimeapps.list" = lib.mkIf hasDesktop { force = true; };
        "nixpkgs/config.nix".text = ''
          {
            allowUnfree = true;
          }
        '';
        "jj/config.toml" = {
          enable = config.home-manager.users.lilly.programs.jujutsu.enable;
          source = ../dotfiles/lilly/jj/config.toml;
        };
        "gram/settings.jsonc" = {
          enable = hasDevEnv;
          source = ../dotfiles/lilly/gram-settings.jsonc;
        };
      };
      home.file = {
        ".ssh/config".source = ../dotfiles/lilly/ssh/config;
        ".ssh/id_code_sign.pub".source = ../dotfiles/lilly/ssh/id_code_sign.pub;
        ".ssh/id_lilly@ccc.pub".source = ../dotfiles/lilly/ssh/id_lilly_ccc.pub;
        ".ssh/id_lilly@lly.sh.pub".source = ../dotfiles/lilly/ssh/id_lilly_lly.sh.pub;
        ".ssh/id_lilly@fux.pub".source = ../dotfiles/lilly/ssh/id_lilly_fux.pub;
        ".ssh/id_lilly@mafiasi.pub".source = ../dotfiles/lilly/ssh/id_lilly_mafiasi.pub;
        ".ssh/id_lilly@hanse.de.pub".source = ../dotfiles/lilly/ssh/id_lilly_hanse.pub;
        ".ssh/id_lilly@eurofurence.pub".source = ../dotfiles/lilly/ssh/id_lilly_eurofurence.pub;
        ".ssh/id_sell@b1-systems.de.pub".source = ../dotfiles/lilly/ssh/id_sell_b1.pub;
        ".ietf/ietf.config".source = ../dotfiles/lilly/ietf.config;
      };
      programs.direnv = import ../dotfiles/lilly/direnv;
      programs.git = import ../dotfiles/lilly/git.nix { inherit lib pkgs; };
      programs.fish = import ../dotfiles/lilly/fish.nix;
      programs.helix = import ../dotfiles/lilly/helix.nix { inherit lib pkgs config; };
      programs.jujutsu = {
        enable = true;
        ediff = lib.mkForce false;
      };
      programs.foot = lib.mkIf hasDesktop {
        enable = true;
        settings = {
          main = {
            font = "monospace:size=11";
            initial-color-theme = "light";
          };
        };
      };
      home.pointerCursor = lib.mkIf hasDesktop {
        enable = true;
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Classic";
        size = 24;
      };
    };

    sops = {
      secrets."lilly/kubeconfig.yml" = lib.mkIf hasDevEnv {
        owner = "lilly";
        group = "nogroup";
        sopsFile = ../dotfiles/lilly/kubectl/config.secret.yml;
        path = "/home/lilly/.kube/config";
        key = ""; # force sops-nix to output the whole file and not just extract one key from the yaml content
      };
      secrets."age-key.txt" = lib.mkIf hasDevEnv {
        sopsFile = ../data/shared-secrets/age-key.txt;
        owner = "lilly";
        format = "binary";
        path = "/home/lilly/.config/sops/age/keys.txt";
        key = ""; # force sops-nix to output the whole file and not just extract one key from the yaml content
      };
    };
  };
}
