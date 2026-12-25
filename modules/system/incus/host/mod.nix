_: {
  flake.modules.nixos.incus_host =
    { config, pkgs, ... }:
    let
      credentials = config.clan.core.vars.generators.incus-host-tls.files;
    in
    {
      clan.core.vars.generators.incus-host-tls = {
        files.key = {
          secret = true;
          owner = "root";
          mode = "0600";
        };

        files.cert.secret = false;

        runtimeInputs = [ pkgs.openssl ];

        script = ''
          openssl req \
            -new \
            -x509 \
            -newkey ec \
            -pkeyopt ec_paramgen_curve:secp384r1 \
            -noenc \
            -sha384 \
            -days 3650 \
            -subj "/CN=${config.networking.hostName}" \
            -addext "basicConstraints=critical,CA:FALSE" \
            -addext "keyUsage=critical,digitalSignature" \
            -addext "extendedKeyUsage=serverAuth" \
            -addext "subjectAltName=DNS:${config.networking.hostName},IP:127.0.0.1,IP:::1" \
            -keyout "$out/key" \
            -out "$out/cert"
        '';
      };

      systemd.services.incus.serviceConfig.BindReadOnlyPaths = [
        "${credentials.cert.path}:/var/lib/incus/server.crt"
        "${credentials.key.path}:/var/lib/incus/server.key"
      ];

      environment.systemPackages = [
        (pkgs.runCommand "incus-migrate" { } ''
          mkdir -p $out/bin
          ln -s ${pkgs.incus}/bin/incus-migrate $out/bin/incus-migrate
        '')
      ];

      virtualisation.incus = {
        enable = true;
        package = pkgs.incus;

        ui.enable = true;

        preseed = {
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

            {
              name = "portable";
              description = "Portable VMs with cross-vendor live migration";

              config = {
                "migration.stateful" = "true";
                "raw.qemu" = "-cpu Haswell-v4,vendor=GenuineIntel,pcid=off,enforce";
              };
            }
          ];
        };
      };
    };
}
