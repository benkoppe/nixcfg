{ self, inputs, ... }:
{
  flake.modules.hjem.antigravity =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      inherit (lib.strings) escapeShellArg;

      dir = "${config.xdg.config.directory}/antigravity";

      configRoot = "antigravity/config";

      agy = pkgs.runCommand "agy" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
        makeWrapper ${inputs.llm-agents.packages.${system}.antigravity-cli}/bin/agy $out/bin/agy \
          --prefix PATH : ${lib.makeBinPath [ pkgs.ripgrep ]} \
          --set AGY_CLI_DISABLE_AUTO_UPDATE true \
          --set ANTIGRAVITY_GEMINI_DIR ${escapeShellArg dir} \
          --set ANTIGRAVITY_APP_DATA_DIR ${escapeShellArg "${dir}/antigravity-cli"} \
          --run ${escapeShellArg ''
            case "''${1-}" in
              agentapi|multicall|plugin-cli) ;;
              *) set -- ${escapeShellArg "--gemini_dir=${dir}"} "$@" ;;
            esac
          ''}
      '';
    in
    {
      imports = with self.modules.hjem; [
        agents
        mcp
      ];

      packages = [ agy ];

      xdg.config.files = {
        "${configRoot}/mcp_config.json" = {
          generator = lib.generators.toJSON { };
          value = {
            mcpServers = lib.mapAttrs (
              _: s:
              if s.url != null then
                { inherit (s) url; } // lib.optionalAttrs (s.headers != { }) { inherit (s) headers; }
              else
                { inherit (s) command args; } // lib.optionalAttrs (s.env != { }) { inherit (s) env; }
            ) (lib.filterAttrs (_: s: s.enabled) config.agents.mcp.servers);
          };
        };

        "antigravity/antigravity-cli/settings.json" = {
          type = "copy"; # agy rewrites this when preferences change.
          generator = lib.generators.toJSON { };
          value = {
            "$schema" = "https://antigravity.google/schemas/v1/settings.json";

            altScreenMode = "always";
            pickerGrouping = "grouped";
            agentMode = "auto";

            verbosity = "high";
            useTerminalCursor = true;
            historySize = -1;

            # Telemetry is an account setting; change it in /config.
            showFeedbackSurvey = false;
            showTips = false;
            useG1Credits = false;
          };
        };

        "${configRoot}/rules/nixcfg.md".text = ''
          ---
          trigger: always_on
          ---
          - Prefer nix3 commands over nix2 commands.
        '';
      }
      // lib.mapAttrs' (
        name: source: lib.nameValuePair "${configRoot}/skills/${name}" { inherit source; }
      ) config.agents.skills.final
      // lib.mapAttrs' (
        name: source: lib.nameValuePair "${configRoot}/agents/${name}.md" { inherit source; }
      ) config.agents.subagents.final;
    };
}
