{
  config,
  lib,
  pkgs,
  ...
}:
let
  # homeConfig = config.home-manager.users.lilly;
  isUserEnabled = config.custom.user.enable;
  cfg = config.custom.niri;
in
{
  # option definitions
  options = with lib.options; {
    custom.niri = {
      enable = mkEnableOption "a configured niri desktop environment";
    };
  };

  # implementation
  config = lib.mkIf cfg.enable {
    #
    # general system configuration
    #
    custom.desktopApps.enableCommon = true;
    programs.niri.enable = true;
    programs.niri.package = pkgs.niri;
    qt.style = "adwaita";
    services.gvfs.enable = true;

    # try to force programs into XDG compliance by explicitly setting
    # XDG environment variables but pointing to their default locations
    xdg.directories.enable = true;

    # noctalia requirements
    networking.networkmanager.enable = true;
    services.power-profiles-daemon.enable = true;
    services.upower.enable = true;

    # use oo7 as secret-service provider
    services.oo7.enable = true;

    # configure my preferred system fonts
    fonts = {
      packages = with pkgs; [
        inter
        maple-mono.variable
        nerd-fonts.symbols-only
      ];
      fontconfig.defaultFonts = {
        sansSerif = [
          "Symbols Nerd Font"
          "Inter"
        ];
        monospace = [
          "Maple Mono"
          "Symbols Nerd Font Mono"
        ];
      };
    };

    # configure desktop portals to use standard gtk portal (which is recommended by niri)
    xdg.portal = {
      enable = true;
      wlr.enable = true;
      xdgOpenUsePortal = true;
      extraPortals = with pkgs; [ xdg-desktop-portal-gtk ];
    };

    # enable pipewire audio handling with compatibility layers
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };

    environment.systemPackages = with pkgs; [
      xwayland-satellite
      nemo # standard file manager
      nautilus # needed for "open file" dialogs
      loupe
      trash-cli
      wl-mirror
    ];

    programs.noctalia = {
      enable = true;
      recommendedServices.enable = true;
    };

    #
    # user-specific settings rendered via home-manager
    #
    home-manager.users.lilly = lib.mkIf isUserEnabled {
      services.ssh-agent.enable = true;
      home.sessionVariables.SSH_AUTH_SOCK = "/run/user/1000/ssh-agent";
      xdg.configFile."noctalia/config.toml".source = ../dotfiles/lilly/noctalia.toml;

      # set icon theme for gtk
      # crucially, this only renders ~/.config/gtk-4.0/settings.ini so that theming can still be done from noctalia
      gtk = {
        enable = true;
        iconTheme.package = pkgs.papirus-icon-theme;
        iconTheme.name = "Papirus";
      };

      wayland.windowManager.niri = {
        enable = true;
        extraConfig = (lib.readFile ../dotfiles/lilly/niri.kdl);
      };
    };
  };
}
