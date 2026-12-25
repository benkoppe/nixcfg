{ self, ... }:
{
  flake.modules.generic.incus_client =
    { config, pkgs, ... }:
    let
      inherit (config.system) primaryUser;
    in
    {
      clan.core.vars.generators.incus-client-tls = {
        files.key = {
          secret = true;
          owner = primaryUser;
          mode = "0600";
        };

        files.cert.secret = false;

        runtimeInputs = [ pkgs.incus.client ];

        script = ''
          export INCUS_CONF="$TMPDIR/incus"

          incus remote generate-certificate \
            --tls-cert "$out/cert" \
            --tls-key "$out/key"
        '';
      };

      hjem.extraModules = with self.modules.hjem; [
        incus_client
      ];
    };

  flake.modules.hjem.incus_client =
    {
      config,
      osConfig,
      pkgs,
      lib,
      ...
    }:
    let
      credentials = osConfig.clan.core.vars.generators.incus-client-tls.files;
    in
    {
      packages = [ pkgs.incus.client ];

      environment.sessionVariables.INCUS_CONF = "${config.xdg.config.directory}/incus";

      xdg.config.files = lib.mkIf (config.user == osConfig.system.primaryUser) {
        "incus/client.key" = {
          source = credentials.key.path;
          followSymlinks = false;
        };
        "incus/client.crt".source = credentials.cert.path;
      };
    };

}
