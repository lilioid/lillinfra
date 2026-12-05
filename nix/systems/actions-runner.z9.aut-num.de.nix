{ config, pkgs, lib, ... }: {
  custom.preset = "aut-sys-vm";

  networking.nameservers = [ "2620:fe::fe" ];

  # setup runner
  virtualisation.docker = {
    enable = true;
    autoPrune.enable = true;
  };
  networking.firewall.allowedTCPPorts = [ 45540 45541 45542 ];
  services.forgejo-actions-runner = {
    package = pkgs.forgejo-runner;
    instances."git.hanse.de-nix" = {
      enable = true;
      name = "aut-sys-runner--nix";
      # tokenFile = config.sops.templates."forgejo-actions-runner/tokenFile".path;
      url = "https://git.hanse.de/";
      labels = [
        "nixos-latest:docker://git.hanse.de/lilly/lillinfra-nix-builder"
      ];
      settings = {
        server.connections."git-hanse-de" = {
          url = "https://git.hanse.de/";
          uuid = "9cc4fa8f-ad08-4068-9589-7dd81aca8f2a";
        };
        runner.capacity = 1;
        cache.proxy_port = 45541;
        container = {
          privileged = true;
          docker_host = "automount";
          valid_volumes = ["shared-nix-store"];
        };
      };
      secrets = {
        server.connections."git-hanse-de".token_url = config.sops.secrets."forgejo-actions-runner/token".path;
      };
    };

  };

  # provide registration token to runner
  sops.secrets."forgejo-actions-runner/token" = {};
  # sops.secrets."forgejo-actions-runner/registration-token" = {};
  # sops.templates."forgejo-actions-runner/tokenFile".content = ''
  #   TOKEN=${config.sops.placeholder."forgejo-actions-runner/registration-token"}
  # '';

  custom.autoUpgrade = {
    enable = true;
    mode = "reboot";
  };

  # DO NOT CHANGE
  # this defines the first version of NixOS that was installed on the machine so that programs with non-migratable data files are kept compatible
  home-manager.users.lilly.home.stateVersion = "25.11";
  system.stateVersion = "25.11";
}
