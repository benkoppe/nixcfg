_: {
  flake.modules.nixos.incus =
    { config, pkgs, ... }:
    {
      environment.systemPackages = [
        (pkgs.runCommand "incus-migrate" { } ''
          mkdir -p $out/bin
          ln -s ${pkgs.incus}/bin/incus-migrate $out/bin/incus-migrate
        '')
      ];

      networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
        8443
      ];

      virtualisation.incus = {
        enable = true;
        package = pkgs.incus;

        ui.enable = true;

        preseed = {
          config = {
            "core.https_address" = ":8443";
          };

          profiles = [
            {
              name = "default";

              devices = {
                root = {
                  type = "disk";
                  path = "/";
                  pool = "local";
                  size = "16GiB";
                };

                eth0 = {
                  type = "nic";
                  nictype = "bridged";
                  parent = "pvevirt";
                  name = "eth0";
                };
              };
            }
          ];
        };
      };
    };
}
