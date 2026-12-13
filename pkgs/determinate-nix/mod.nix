{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      extended = pkgs.extend inputs.determinate-nix.overlays.internal;
      nix = extended.nixComponents2.nix-everything.overrideScope (
        _: prev:
        {
          wasmtime = null;
          nix-store = (prev.nix-store.override { enableWasm = false; }).overrideAttrs {
            mesonBuildDir = "meson-build-dir";
          };
          nix-expr = prev.nix-expr.override { enableWasm = false; };

          opentelemetry-cpp = pkgs.emptyDirectory;
          sentry-native = pkgs.emptyDirectory;
          nix-cli = prev.nix-cli.overrideAttrs (old: {
            buildInputs = lib.remove pkgs.emptyDirectory old.buildInputs;
            mesonFlags =
              lib.filter (
                flag:
                !(lib.hasPrefix "-Dsentry=" flag)
                && !(lib.hasPrefix "-Dotel=" flag)
                && !(lib.hasPrefix "-Dcrashpad-handler=" flag)
              ) old.mesonFlags
              ++ [
                "-Dsentry=disabled"
                "-Dotel=disabled"
              ];
          });
        }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
          # libgit2's checkout::icase tests fail on APFS.
          libgit2 = extended.nixDependencies2.libgit2.overrideAttrs { doCheck = false; };
        }
      );
    in
    {
      packages.determinate-nix = nix.overrideAttrs { doCheck = false; };
    };
}
