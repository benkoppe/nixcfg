{ self, inputs, ... }:
{
  flake.modules.hjem.rex =
    { pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) isDarwin system;
      rexPackage = inputs.rex.packages.${system}.rex;

      # Match the server bundled with Rex.app.
      rexCli =
        if isDarwin then
          pkgs.writeShellScriptBin "rex" ''
            exec "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex" "$@"
          ''
        else
          rexPackage;

      rexSkill = pkgs.runCommand "rex-skill" { } ''
        export HOME=$TMPDIR/home
        ${rexPackage}/bin/rex skill setup --agent opencode --autostart=false >/dev/null
        cp -r $HOME/.agents/skills/rex $out
      '';

      rexClaudePlugin = pkgs.runCommand "rex-claude-plugin" { nativeBuildInputs = [ pkgs.jq ]; } ''
        export HOME=$TMPDIR/home
        ${rexPackage}/bin/rex skill setup --agent claude --autostart=false >/dev/null
        mkdir -p $out/.claude-plugin $out/hooks
        echo '{"name":"rex"}' > $out/.claude-plugin/plugin.json
        jq '{hooks}' $HOME/.claude/settings.json > $out/hooks/hooks.json
      '';
    in
    {
      imports = with self.modules.hjem; [
        agents
        mcp
        rex-resume
      ];

      packages = [ rexCli ];

      files.".claude/skills/rex-hooks".source = rexClaudePlugin;

      xdg.config.files."rex/init.lua".text = builtins.readFile ./init.lua;

      agents = {
        skills.entries.rex = rexSkill;
        mcp.servers.superlogical.url = "https://www.superlogical.com/rex/community-mcp";
      };
    };
}
