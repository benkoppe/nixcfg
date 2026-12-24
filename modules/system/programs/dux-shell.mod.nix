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
      xdg.config.files."dms/settings.json" = {
        generator = lib.generators.toJSON { };
        value = {
          currentThemeName = "dynamic";
          currentThemeCategory = "dynamic";
          clockFormat = "12h";
          useFahrenheit = true;
          barElevationEnabled = false;
          scrollTitleEnabled = false;
          appIdSubstitutions = [ ];
          appDrawerSectionViewModes = {
            apps = "list";
          };
          useAutoLocation = true;
          cursorSettings = {
            theme = "System Default";
            size = 24;
            niri = {
              hideWhenTyping = false;
              hideAfterInactiveMs = 0;
            };
            hyprland = {
              hideOnKeyPress = false;
              hideOnTouch = false;
              inactiveTimeout = 0;
            };
            dwl = {
              cursorHideTimeout = 0;
            };
          };
          osdAlwaysShowValue = true;
          osdPosition = 4;
          osdPowerProfileEnabled = true;
          barConfigs = [
            {
              id = "default";
              name = "Main Bar";
              enabled = true;
              position = 0;
              screenPreferences = [ "all" ];
              showOnLastDisplay = true;
              leftWidgets = [
                {
                  id = "focusedWindow";
                  enabled = true;
                  focusedWindowCompactMode = true;
                }
                {
                  id = "launcherButton";
                  enabled = false;
                  launcherLogoMode = "os";
                }
              ];
              centerWidgets = [
                {
                  id = "launcherButton";
                  enabled = true;
                  launcherLogoMode = "os";
                }
                {
                  id = "workspaceSwitcher";
                  enabled = true;
                  showWorkspaceIndex = true;
                }
                {
                  id = "runningApps";
                  enabled = true;
                  runningAppsCompactMode = true;
                  runningAppsGroupByApp = false;
                  runningAppsCurrentWorkspace = true;
                  runningAppsCurrentMonitor = true;
                }
              ];
              rightWidgets = [
                {
                  id = "systemTray";
                  enabled = true;
                }
                {
                  id = "clipboard";
                  enabled = true;
                }
                {
                  id = "cpuUsage";
                  enabled = true;
                  minimumWidth = false;
                }
                {
                  id = "memUsage";
                  enabled = true;
                  minimumWidth = false;
                  showSwap = true;
                }
                {
                  id = "diskUsage";
                  enabled = true;
                  mountPath = "/";
                }
                {
                  id = "notificationButton";
                  enabled = true;
                }
                {
                  id = "privacyIndicator";
                  enabled = true;
                }
                {
                  id = "music";
                  enabled = true;
                }
                {
                  id = "battery";
                  enabled = true;
                }
                {
                  id = "controlCenterButton";
                  enabled = true;
                  showMicPercent = true;
                }
                {
                  id = "weather";
                  enabled = true;
                }
                {
                  id = "clock";
                  enabled = true;
                  clockCompactMode = false;
                }
              ];
              spacing = 2;
              innerPadding = 4;
              bottomGap = 0;
              transparency = 1;
              widgetTransparency = 1;
              squareCorners = false;
              noBackground = true;
              maximizeWidgetIcons = false;
              maximizeWidgetText = false;
              widgetPadding = 8;
              gothCornersEnabled = false;
              gothCornerRadiusOverride = false;
              gothCornerRadiusValue = 12;
              borderEnabled = false;
              borderColor = "surfaceText";
              borderOpacity = 1;
              borderThickness = 1;
              widgetOutlineEnabled = false;
              widgetOutlineColor = "primary";
              widgetOutlineOpacity = 1;
              widgetOutlineThickness = 1;
              fontScale = 1;
              iconScale = 1;
              autoHide = false;
              autoHideDelay = 250;
              showOnWindowsOpen = false;
              openOnOverview = false;
              visible = true;
              popupGapsAuto = true;
              popupGapsManual = 44;
              maximizeDetection = true;
              scrollEnabled = true;
              scrollXBehavior = "focusWindow";
              scrollYBehavior = "focusWindow";
              shadowIntensity = 0;
              shadowOpacity = 60;
              shadowColorMode = "text";
              shadowCustomColor = "#000000";
              clickThrough = false;
              followInterfaceStyle = true;
              widgetFollowInterfaceStyle = true;
            }
          ];
          builtInPluginSettings = {
            dms_settings_search = {
              trigger = "?";
            };
            dms_qr_generator = {
              trigger = "qrg";
            };
            dms_power = {
              trigger = "pw";
            };
            dms_clipboard_search = {
              trigger = "cb";
            };
          };
          clipboardEnterToPaste = true;
          configVersion = 42;
          radiusStrength = 38;
          dockConfigs = [
            {
              id = "dock";
              name = "Dock";
              enabled = true;
              screenPreferences = [ "all" ];
              showOnLastDisplay = true;
              position = 1;
              mode = "compact";
              middleClickAction = "close";
              taskbarAlign = "center";
              widgetExpansion = "popout";
              iconSize = 40;
              spacing = 8;
              itemSpacing = 4;
              margin = 0;
              bottomGap = -16;
              transparency = 1;
              followInterfaceStyle = true;
              autoHide = true;
              smartAutoHide = false;
              useOverlayLayer = false;
              editOnRightClick = false;
              showOnFullscreen = false;
              openOnOverview = false;
              groupByApp = false;
              separatePinnedAndRunningApps = false;
              restoreSpecialWorkspaceOnClick = false;
              isolateDisplays = false;
              indicatorStyle = "line";
              borderEnabled = false;
              borderColor = "surfaceText";
              borderOpacity = 1;
              borderThickness = 1;
              launcherEnabled = true;
              launcherLogoMode = "os";
              launcherLogoCustomPath = "";
              launcherLogoColorOverride = "";
              launcherLogoSizeOffset = 0;
              launcherLogoBrightness = 0.5;
              launcherLogoContrast = 1;
              maxVisibleApps = 0;
              maxVisibleRunningApps = 0;
              showOverflowBadge = true;
              showTrash = false;
              trashFileManager = "default";
              trashCustomCommand = "";
              magnification = false;
              magnificationScale = 130;
              magnificationProfile = "parabolic";
              magnificationExpand = false;
              order = [ ];
              widgets = [
                {
                  id = "dock_launcher";
                  widgetId = "dockLauncher";
                  enabled = true;
                }
                {
                  id = "dock_apps";
                  widgetId = "appsDock";
                  enabled = true;
                }
                {
                  id = "dock_trash";
                  widgetId = "dockTrash";
                  enabled = true;
                }
              ];
            }
          ];
          dmsWindowsFloatingSeeded = [ "niri" ];

          # lock the auto-logged-in session immediately and after idle (seconds)
          lockAtStartup = true;
          lockBeforeSuspend = true;
          acLockTimeout = 2700; # 45 minutes
          acMonitorTimeout = 3600; # 1 hour
          acPostLockMonitorTimeout = 900; # 15 minutes after screen is locked

          matugenSpec = "2025";
          frameEnabled = false;
          centeringMode = "index";
        };
      };
    };
}
