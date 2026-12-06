{ self, ... }:
{
  flake.modules.nixos.dux-shell = {
    programs.dux-shell = {
      enable = true;

      systemd = {
        enable = true;
        restartIfChanged = true;
      };
    };

    environment.sessionVariables = {
      QT_QPA_PLATFORMTHEME = "gtk3";
    };

    hjem.extraModules = with self.modules.hjem; [
      dux-shell
      dux-shell-theming
      app-icons
    ];
  };

  flake.modules.hjem.dux-shell-theming =
    { lib, ... }:
    {
      rum.desktops.niri.config =
        lib.mkAfter # kdl
          ''
            // Include dms files
            include "dms/colors.kdl"
            include "dms/layout.kdl"
            include "dms/alttab.kdl"
            include "dms/outputs.kdl"
            include "dms/cursor.kdl"
          '';

      # disable niri config validation
      rum.desktops.niri.package = lib.mkForce null;

      rum.programs.ghostty.settings = {
        theme = lib.mkForce "dankcolors";
      };
    };

  # use with dux-shell to provide app icons
  flake.modules.hjem.app-icons =
    { pkgs, ... }:
    {
      packages = with pkgs; [
        kdePackages.breeze-icons
        hicolor-icon-theme
      ];

      xdg.config.files."gtk-3.0/settings.ini".text = ''
        [Settings]
        gtk-icon-theme-name=breeze-dark
      '';
    };

  flake.modules.hjem.dux-shell =
    { lib, ... }:
    {
      # this should be copied to settings.json for the real runtime config
      xdg.config.files."dms/settings-base.json" = {
        generator = lib.generators.toJSON { };
        value = {
          currentThemeName = "dynamic";

          # lock the auto-logged-in session immediately and after idle (seconds)
          lockAtStartup = true;
          lockBeforeSuspend = true;
          acLockTimeout = 1800;
          acMonitorTimeout = 600;
        };
      };
    };
}
