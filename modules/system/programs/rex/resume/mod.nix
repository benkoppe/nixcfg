{
  flake.modules.hjem.rex-resume =
    { lib, pkgs, ... }:
    let
      flags = import ./flags.nix;
      flagsFile = pkgs.writeText "rex-resume-flags.json" (builtins.toJSON flags);
      reporter = pkgs.writers.writePython3 "rex-resume-report" {
        libraries = [ pkgs.python3Packages.psutil ];
      } (builtins.readFile ./agent-hook.py);

      # Codex trusts the command by name across rebuilds.
      report = pkgs.writeShellScriptBin "rex-resume-report" ''
        exec ${reporter} ${flagsFile} "$@"
      '';

      hook = agent: {
        type = "command";
        command = "rex-resume-report ${agent}";
        timeout = 5;
      };
    in
    {
      packages = [ report ];

      xdg.config.files."opencode/plugins/rex-resume/tui.js".source = ./opencode.js;
      xdg.data.files."nvim/site/plugin/rex-resume.lua".source = ./nvim.lua;

      # Resumed sessions may only report on the first prompt.
      xdg.config.files."codex/hooks.json" = {
        generator = lib.generators.toJSON { };
        value.hooks = lib.genAttrs [ "SessionStart" "UserPromptSubmit" ] (_: [
          { hooks = [ (hook "codex") ]; }
        ]);
      };
      xdg.config.files."antigravity/config/hooks.json" = {
        generator = lib.generators.toJSON { };
        value.rex-resume = lib.genAttrs [ "SessionStart" "PreInvocation" ] (_: [ (hook "agy") ]);
      };

      xdg.config.files."rex/resume-flags.lua".text = "return ${lib.generators.toLua { } flags}";
      xdg.config.files."rex/resume.lua".source = ./resume.lua;
      xdg.config.files."rex/init.lua".text = lib.mkBefore ''
        require("resume")
      '';
    };
}
