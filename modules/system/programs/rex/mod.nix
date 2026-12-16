{ self, inputs, ... }:
{
  flake.modules.nixos.rex =
    { config, lib, ... }:
    {
      imports = [ inputs.rex.nixosModules.default ];

      hjem.extraModules = with self.modules.hjem; [ rex ];

      clan.core.vars.generators.rex-tailscale-auth-key = {
        prompts.key.persist = true;
        share = true;
      };

      services.tailscale = {
        enable = true;
        authKeyFile = config.clan.core.vars.generators.rex-tailscale-auth-key.files.key.path;
        extraSetFlags = [ "--accept-routes=false" ];
      };

      services.rex.loginServer =
        let
          principals = [
            "tailscale:benkoppe@github"
            "tailscale:tag:admin-personal-device"
          ];
        in
        {
          enable = true;

          accounts.ben = { inherit principals; };
          defaults = lib.genAttrs principals (_: "ben");
          tailscaleServe.enable = true;
        };
    };
}
