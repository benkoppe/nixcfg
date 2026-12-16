{ self, inputs, ... }:
{
  flake.modules.hjem.plannotator =
    { lib, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      plannotator = inputs.llm-agents.packages.${system}.plannotator;
    in
    {
      key = "nixcfg#hjem.plannotator";
      imports = [ self.modules.hjem.agents ];
      packages = [ plannotator ];

      agents.skills.entries = lib.genAttrs [
        "plannotator"
        "plannotator-annotate"
        "plannotator-inbox"
        "plannotator-last"
        "plannotator-review"
      ] (name: "${plannotator.src}/apps/skills/core/${name}");
    };
}
