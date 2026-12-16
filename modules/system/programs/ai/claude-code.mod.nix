{ self, inputs, ... }:
{
  flake.modules.hjem.claude-code =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;

      mcpJson = pkgs.writeText "claude-mcps.json" (
        lib.generators.toJSON { } {
          mcpServers = lib.mapAttrs (
            _: s:
            if s.url != null then
              {
                type = "http";
                inherit (s) url;
              }
              // lib.optionalAttrs (s.headers != { }) { inherit (s) headers; }
            else
              {
                type = "stdio";
                inherit (s) command args;
              }
              // lib.optionalAttrs (s.env != { }) { inherit (s) env; }
          ) (lib.filterAttrs (_: s: s.enabled) config.agents.mcp.servers);
        }
      );

      mcpPlugin = pkgs.runCommand "claude-nix-plugin" { } ''
        install -Dm644 ${
          pkgs.writeText "plugin.json" (lib.generators.toJSON { } { name = "nix"; })
        } $out/.claude-plugin/plugin.json
        install -Dm644 ${mcpJson} $out/.mcp.json
      '';
    in
    {
      imports = with self.modules.hjem; [
        agents
        mcp
      ];

      packages = [
        inputs.llm-agents.packages.${system}.claude-code
        pkgs.ripgrep
      ];

      files = {
        ".claude/skills/nix-mcps".source = mcpPlugin;

        ".claude/settings.json" = {
          type = "copy";
          generator = lib.generators.toJSON { };
          value = {
            "$schema" = "https://json.schemastore.org/claude-code-settings.json";

            skipWebFetchPreflight = true;

            env = {
              CLAUDE_CODE_EAGER_FLUSH = "1";
              USE_BUILTIN_RIPGREP = "0";

              CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";
              DISABLE_AUTO_COMPACT = "1";
              ENABLE_TOOL_SEARCH = "auto:5";

              CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
              DISABLE_UPDATES = "1";
              DISABLE_ERROR_REPORTING = "1";
              DISABLE_INSTALLATION_CHECKS = "1";
            };

            enabledPlugins = {
              "clangd-lsp@claude-plugins-official" = true;
              "code-review@claude-plugins-official" = true;
              "code-simplifier@claude-plugins-official" = true;
              "ralph-loop@claude-plugins-official" = true;
              "rust-analyzer-lsp@claude-plugins-official" = true;
            };

            attribution.commit = "";
            attribution.pr = "";
          };
        };
      }
      // lib.mapAttrs' (
        name: source: lib.nameValuePair ".claude/skills/${name}" { inherit source; }
      ) config.agents.skills.final
      // lib.mapAttrs' (
        name: source: lib.nameValuePair ".claude/agents/${name}.md" { inherit source; }
      ) config.agents.subagents.final;
    };
}
