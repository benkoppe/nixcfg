{ self, ... }:
{
  flake.clan = {
    inventory.instances.incus.module.input = "self";

    modules.incus = {
      _class = "clan.service";

      manifest = {
        name = "incus";
        description = "Incus virtualization hosts and management clients";
        categories = [ "System" ];
        readme = "Manage Incus hosts and their authorized clients.";
      };

      roles.host = {
        description = "Incus virtualization host";

        perInstance.nixosModule = {
          imports = [ self.modules.nixos.incus_host ];
        };
      };

      roles.client = {
        description = "Incus administrative client";

        perInstance = {
          nixosModule = {
            imports = [ self.modules.generic.incus_client ];
          };

          darwinModule = {
            imports = [ self.modules.generic.incus_client ];
          };
        };
      };
    };
  };
}
