{ self, ... }:
{
  flake.clan = {
    inventory.instances.incus.module.input = "self";

    modules.incus = { lib, clanLib, ... }: {
      _class = "clan.service";

      manifest = {
        name = "incus";
        description = "Incus virtualization hosts and management clients";
        categories = [ "System" ];
        readme = "Manage Incus hosts and their authorized clients.";
      };

      roles.host = {
        description = "Incus virtualization host";

        interface.options.port = lib.mkOption {
          type = lib.types.port;
          default = 8443;
          description = "Incus HTTPS API port";
        };

        perInstance = { settings, ... }: {
          nixosModule = { config, ... }: {
            imports = [ self.modules.nixos.incus_host ];

            networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
              settings.port
            ];

            virtualisation.incus.preseed.config."core.https_address" = ":${toString settings.port}";
          };
        };
      };

      roles.client = {
        description = "Incus administrative client";

        perInstance =
          { roles, ... }:
          let
            hosts = roles.host.machines;

            client =
              { config, ... }:
              {
                imports = [ self.modules.generic.incus_client ];

                environment.etc = {
                  "incus/config.yml".text = builtins.toJSON {
                    remotes = lib.mapAttrs (name: host: {
                      addr = "https://${name}:${toString host.settings.port}";
                    }) hosts;
                  };
                }
                // lib.mapAttrs' (
                  machine: _:
                  lib.nameValuePair "incus/servercerts/${machine}.crt" {
                    text = clanLib.getPublicValue {
                      flake = config.clan.core.settings.directory;
                      inherit machine;
                      generator = "incus-host-tls";
                      file = "cert";
                    };
                  }
                ) hosts;
              };
          in
          {
            nixosModule = client;
            darwinModule = client;
          };
      };
    };
  };
}
