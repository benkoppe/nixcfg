{ inputs, ... }:
{
  flake.modules.hjem.t3code =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      package = inputs.llm-agents.packages.${system}.t3code;
      port = config.t3code.tailscalePort;
    in
    {
      key = "nixcfg#hjem.t3code";

      options.t3code.tailscalePort = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = null;
        description = "Port for the T3 Code server on the Tailscale IPv4 address. Null disables the service.";
      };

      config.packages = [ package ];
      config.systemd.services.t3code = lib.mkIf (port != null) {
        description = "T3 Code server";
        wantedBy = [ "default.target" ];
        enableDefaultPath = false;
        script = ''
          host="$(${lib.getExe pkgs.tailscale} ip -4)"
          test -n "$host"
          exec ${lib.getExe package} serve --host "$host" --port ${toString port}
        '';
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = "10s";
        };
      };
    };
}
