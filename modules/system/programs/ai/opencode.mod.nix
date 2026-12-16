{ self, inputs, ... }:
{
  flake.modules.hjem.opencode =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;

      llm-agents = inputs.llm-agents.packages.${system};
      # Rex's sidebar icon and resume rule both expect "opencode".
      opencode2 = pkgs.runCommand "opencode2" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
        makeWrapper ${llm-agents.opencode2}/bin/.opencode2-wrapped $out/bin/opencode2 \
          --argv0 opencode \
          --prefix PATH : ${lib.makeBinPath [ pkgs.ripgrep ]}
        ln -s opencode2 $out/bin/opencode
      '';
    in
    {
      imports = with self.modules.hjem; [
        agents
        mcp
      ];
      packages = [ opencode2 ];

      xdg.config.files = {
        "opencode/opencode.json" = {
          generator = lib.generators.toJSON { };
          value = {
            "$schema" = "https://opencode.ai/config.json";

            update = "disable";

            plugins = [
              {
                package = "@plannotator/opencode@${llm-agents.plannotator.version}";
                options.workflow = "manual";
              }
            ];

            mcp.servers = lib.mapAttrs (
              _: s:
              {
                disabled = !s.enabled;
              }
              // (
                if s.url != null then
                  {
                    type = "remote";
                    inherit (s) url;
                  }
                  // lib.optionalAttrs (s.headers != { }) { inherit (s) headers; }
                else
                  {
                    type = "local";
                    command = [ s.command ] ++ s.args;
                  }
                  // lib.optionalAttrs (s.env != { }) { environment = s.env; }
              )
            ) config.agents.mcp.servers;

            # Agent files without `mode` load as primary agents.
            agents = lib.mapAttrs (_: _: { mode = "subagent"; }) config.agents.subagents.final;
          };
        };
      }
      // lib.mapAttrs' (
        name: source: lib.nameValuePair "opencode/agents/${name}.md" { inherit source; }
      ) config.agents.subagents.final;
    };
}
