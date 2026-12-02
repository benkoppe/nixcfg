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
      imports = with self.modules.hjem; [ ai-setup ];

      packages = [ agy ];

      xdg.config.files."antigravity/antigravity-cli/settings.json" = {
        type = "copy"; # agy rewrites this when preferences change.
        generator = lib.generators.toJSON { };
        value = {
          "$schema" = "https://antigravity.google/schemas/v1/settings.json";

          altScreenMode = "always";
          pickerGrouping = "grouped";
          agentMode = "auto";

          verbosity = "high";
          useTerminalCursor = true;
          historySize = -1; # Keep it all.

          # Telemetry consent is stored in the Google account and can't be set
          # here; disable it manually with /config inside agy.
          showFeedbackSurvey = false;
          showTips = false;
          useG1Credits = false;
        };
      };

      xdg.config.files."antigravity/config/rules/nixcfg.md".text = ''
        ---
        trigger: always_on
        ---
        - Prefer nix3 commands over nix2 commands.
      '';
    };
}
