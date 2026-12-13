{
  perSystem =
    { pkgs, lib, ... }:
    {
      packages.herdr-autoname = pkgs.rustPlatform.buildRustPackage {
        pname = "herdr-autoname";
        version = "0.2.0";

        src = lib.cleanSourceWith {
          src = ./.;
          filter =
            path: _type:
            !builtins.elem (baseNameOf path) [
              "target"
              "mod.nix"
            ];
        };
        cargoLock.lockFile = ./Cargo.lock;

        # Herdr expects the manifest at the plugin root and resolves commands from it.
        postInstall = ''
          cp herdr-plugin.toml $out/
        '';

        meta = {
          description = "Automatic Herdr tab names and workspace/agent jump indexes";
          license = lib.licenses.mit;
          mainProgram = "herdr-autoname";
        };
      };
    };
}
