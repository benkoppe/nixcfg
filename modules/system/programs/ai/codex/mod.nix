{ self, inputs, ... }:
{
  flake.modules.hjem.codex =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;

      package = inputs.llm-agents.packages.${system}.codex;

      # Daemon hooks have no access to the Rex pane's terminal.
      codex = pkgs.runCommand "codex" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
        makeWrapper ${package}/bin/codex $out/bin/codex \
          --set CODEX_HOME ${lib.escapeShellArg "${config.xdg.config.directory}/codex"} \
          --run ${lib.escapeShellArg ''
            if [ -n "''${OSC7577_TOKEN-}" ]; then set -- --no-daemon "$@"; fi
          ''}
        ln -s ${package}/bin/codex-code-mode-host $out/bin/
      '';

      mdToCodexAgent = pkgs.writers.writePython3 "md-to-codex-agent" {
        libraries = with pkgs.python3Packages; [
          pyyaml
          tomli-w
        ];
      } (builtins.readFile ./agent.py);
    in
    {
      imports = with self.modules.hjem; [
        agents
        mcp
      ];

      packages = [ codex ];

      xdg.config.files = {
        "codex/config.toml" = {
          type = "copy";
          generator = pkgs.writers.writeTOML "codex-config.toml";
          value = {
            approval_policy = "on-request";
            check_for_update_on_startup = false;
            commit_attribution = "";

            mcp_servers = lib.mapAttrs (
              _: s:
              {
                inherit (s) enabled;
              }
              // (
                if s.url != null then
                  { inherit (s) url; } // lib.optionalAttrs (s.headers != { }) { http_headers = s.headers; }
                else
                  { inherit (s) command args; } // lib.optionalAttrs (s.env != { }) { inherit (s) env; }
              )
            ) config.agents.mcp.servers;
          };
        };
      }
      // lib.mapAttrs' (
        name: path:
        lib.nameValuePair "codex/agents/${name}.toml" {
          source = pkgs.runCommand "codex-agent-${name}.toml" { } ''
            ${mdToCodexAgent} ${lib.escapeShellArg path} "$out"
          '';
        }
      ) config.agents.subagents.final;
    };
}
