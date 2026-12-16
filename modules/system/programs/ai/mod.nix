{ self, inputs, ... }:
{
  flake.modules.hjem.ai = {
    imports = with self.modules.hjem; [
      opencode
      pi
      codex
      claude-code
      antigravity
    ];
  };

  flake.modules.hjem.ai-setup = {
    key = "nixcfg#hjem.ai-setup";
    imports = with self.modules.hjem; [
      mcp
      agents

      plannotator
    ];

    agents.skills.sources = [ "${inputs.pstack}/pstack/skills" ];
    agents.subagents.sources = [ "${inputs.pstack}/pstack/agents" ];

    agents.skills.entries = {
      iterative-plan-critic = ./shared/skills/iterative-plan-critic;
    };
  };

  flake.modules.hjem.plannotator =
    { lib, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      plannotator = inputs.llm-agents.packages.${system}.plannotator;
    in
    {
      key = "nixcfg#hjem.plannotator";
      packages = [ plannotator ];

      agents.skills.entries = lib.genAttrs [
        "plannotator"
        "plannotator-annotate"
        "plannotator-inbox"
        "plannotator-last"
        "plannotator-review"
      ] (name: "${plannotator.src}/apps/skills/core/${name}");
    };

  flake.modules.hjem.codex =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;

      mcpServers = lib.mapAttrs (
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

      codex =
        let
          codex = inputs.llm-agents.packages.${system}.codex;
        in
        pkgs.runCommand "codex" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
          # With its background server, Codex runs hooks there, away from the
          # terminal, so they can't report the session for OSC 7577 resume.
          makeWrapper ${codex}/bin/codex $out/bin/codex \
            --set CODEX_HOME ${lib.escapeShellArg "${config.xdg.config.directory}/codex"} \
            --run ${lib.escapeShellArg ''
              if [ -n "''${OSC7577_TOKEN-}" ]; then set -- --no-daemon "$@"; fi
            ''}
          ln -s ${codex}/bin/codex-code-mode-host $out/bin/
        '';

      # Codex custom agents are TOML, with the Markdown body as `developer_instructions`.
      mdToCodexAgent =
        pkgs.writers.writePython3 "md-to-codex-agent"
          {
            libraries = with pkgs.python3Packages; [
              pyyaml
              tomli-w
            ];
          }
          ''
            import sys

            import tomli_w
            import yaml

            src, dst = sys.argv[1:]
            head, front, body = open(src).read().split("---\n", 2)
            if head:
                sys.exit(f"{src}: expected YAML frontmatter")
            meta = yaml.safe_load(front)
            agent = {
                "name": meta["name"],
                "description": meta["description"],
                "developer_instructions": body.strip() + "\n",
            }
            with open(dst, "wb") as out:
                tomli_w.dump(agent, out, multiline_strings=True)
          '';
    in
    {
      imports = with self.modules.hjem; [ ai-setup ];

      packages = [ codex ];

      xdg.config.files = {
        "codex/config.toml" = {
          type = "copy";
          generator = pkgs.writers.writeTOML "codex-config.toml";
          value = {
            approval_policy = "on-request";
            check_for_update_on_startup = false;
            commit_attribution = "";

            mcp_servers = mcpServers;
          };
        };
      }
      // lib.mapAttrs' (
        name: path:
        lib.nameValuePair "codex/agents/${name}.toml" {
          source = pkgs.runCommand "codex-agent-${name}.toml" { } "${mdToCodexAgent} ${path} $out";
        }
      ) config.agents.subagents.final;
    };

  flake.modules.hjem.claude-code =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;

      json = pkgs.formats.json { };

      mcpJson = json.generate "claude-mcps.json" {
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
      };

      mcpPlugin = pkgs.runCommand "claude-nix-plugin" { } ''
        install -Dm644 ${json.generate "plugin.json" { name = "nix"; }} $out/.claude-plugin/plugin.json
        install -Dm644 ${mcpJson} $out/.mcp.json
      '';
    in
    {
      imports = with self.modules.hjem; [ ai-setup ];

      packages = [
        inputs.llm-agents.packages.${system}.claude-code
        pkgs.ripgrep
      ];

      agents.skills.targets = [ ".claude/skills" ];
      agents.subagents.targets = [ ".claude/agents" ];

      files.".claude/skills/nix-mcps".source = mcpPlugin;

      files.".claude/settings.json" = {
        type = "copy";
        generator = builtins.toJSON;
        value = {
          "$schema" = "https://json.schemastore.org/claude-code-settings.json";

          env.CLAUDE_CODE_EAGER_FLUSH = "1";
          env.USE_BUILTIN_RIPGREP = "0";

          env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";
          env.DISABLE_AUTO_COMPACT = "1";
          env.ENABLE_TOOL_SEARCH = "auto:5";

          skipWebFetchPreflight = true;
          env.CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
          env.DISABLE_UPDATES = "1";
          env.DISABLE_ERROR_REPORTING = "1";
          env.DISABLE_INSTALLATION_CHECKS = "1";
          # env.DISABLE_TELEMETRY = "1";

          enabledPlugins."clangd-lsp@claude-plugins-official" = true;
          enabledPlugins."code-review@claude-plugins-official" = true;
          enabledPlugins."code-simplifier@claude-plugins-official" = true;
          enabledPlugins."ralph-loop@claude-plugins-official" = true;
          enabledPlugins."rust-analyzer-lsp@claude-plugins-official" = true;

          attribution.commit = "";
          attribution.pr = "";
        };
      };
    };
}
