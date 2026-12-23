{
  self,
  inputs,
  ...
}:
{
  flake.modules.generic.development = {
    nix = {
      registry.llm-agents.flake = inputs.llm-agents;

      # https://discourse.nixos.org/t/why-does-nix-direnv-recommend-setting-nix-settings-keep-outputs/31081
      settings.keep-outputs = true;
    };
  };

  flake.modules.nixos.development = {
    imports = [ self.modules.generic.development ];

    programs.direnv = {
      enable = true;
      enableBashIntegration = true;
      enableZshIntegration = false;
      nix-direnv.enable = true;

      # silent = true;
    };
  };

  flake.modules.darwin.development = {
    imports = [ self.modules.generic.development ];
  };
}
