{ inputs, self, ... }:
{
  flake.modules.hjem.pi =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      llm-agents = inputs.llm-agents.packages.${system};

      agentFiles = map (path: lib.removePrefix "${toString ./agent}/" (toString path)) (
        lib.filesystem.listFilesRecursive ./agent
      );

      piAgentDeps = pkgs.callPackage ./_package.nix { };

      webToolsSource = "${inputs.dmmulroy-dotfiles}/home/.pi/agent/extensions/web-tools";

      webTools = pkgs.runCommand "pi-web-tools" { } ''
        mkdir -p "$out"
        cp -R ${webToolsSource}/. "$out/"
        ln -s ${piAgentDeps}/node_modules "$out/node_modules"
      '';

      extensions = [
        "direnv"
        "notify"
        "questionnaire"
        "slow-mode"
        "stash"
        "statusline"
      ];

      link = name: source: lib.nameValuePair ".pi/agent/${name}" { inherit source; };
    in
    {
      imports = [ self.modules.hjem.mcp ];

      packages = [ llm-agents.pi ];

      files =
        lib.listToAttrs (map (path: link path "${./agent}/${path}") agentFiles)
        // lib.listToAttrs (
          map (name: link "extensions/${name}" "${inputs.pi-agent-extensions}/${name}") extensions
        )
        // {
          ".pi/agent/extensions/web-tools".source = webTools;

          ".pi/agent/mcp.json" = {
            generator = lib.generators.toJSON { };
            value.mcpServers = lib.mapAttrs (
              _: s:
              {
                inherit (s) enabled;
              }
              // (
                if s.url != null then
                  { inherit (s) url; } // lib.optionalAttrs (s.headers != { }) { inherit (s) headers; }
                else
                  { inherit (s) command args; } // lib.optionalAttrs (s.env != { }) { inherit (s) env; }
              )
            ) config.agents.mcp.servers;
          };

          ".pi/agent/settings.json" = {
            generator = lib.generators.toJSON { };
            value = {
              lastChangelogVersion = "99.99.99";
              theme = "tokyonight";
              defaultProvider = "openai-codex";
              defaultModel = "gpt-5.6-sol";
              defaultThinkingLevel = "high";
              compaction.enabled = true;
              followUpMode = "all";
              steeringMode = "one-at-a-time";
              doubleEscapeAction = "tree";
              treeFilterMode = "no-tools";
              enableInstallTelemetry = false;
              terminal.showTerminalProgress = true;
              packages = [ "npm:@plannotator/pi-extension@${llm-agents.plannotator.version}" ];
            };
          };
        };
    };
}
