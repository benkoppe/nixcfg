{ self, ... }:
{
  # Pair once with `browse pair` after installing the browser extension.
  flake.modules.hjem.browse =
    { pkgs, ... }:
    let
      browse = self.packages.${pkgs.stdenv.hostPlatform.system}.browse;

      browseSkill = pkgs.runCommand "browse-skill" { } ''
        export HOME=$TMPDIR/home OPENCODE_BROWSER_AUTO_UPDATE=off OPENCODE_BROWSER_AUTOSTART=0
        mkdir -p $out
        ${browse}/bin/browse skill > $out/SKILL.md
      '';
    in
    {
      imports = with self.modules.hjem; [
        agents
        mcp
      ];

      packages = [ browse ];

      agents = {
        skills.entries.browse = browseSkill;
        mcp.servers.browse = {
          command = "${browse}/bin/browse";
          args = [ "mcp" ];
          env.OPENCODE_BROWSER_AUTO_UPDATE = "off";
        };
      };
    };
}
