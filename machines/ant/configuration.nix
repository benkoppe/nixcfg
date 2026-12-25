{ self, pkgs, ... }:
{
  imports = with self.modules.darwin; [
    basics
    development
    homebrew
    tmignore

    karabiner
    hammerspoon
    browsers
    switch

    macos-defaults

    hjem

    ./apps.nix
  ];

  users.users.ben = {
    home = "/Users/ben";
  };

  hjem.users.ben = {
    user = "ben";
    directory = "/Users/ben";

    imports = with self.modules.hjem; [
      profiles_full

      vesktop
      bitwarden
      colima

      rex
      browse
    ];
  };

  environment.systemPackages = [
    pkgs.incus.client
  ];

  networking =
    let
      hostName = "ant";
    in
    {
      computerName = hostName;
      localHostName = hostName;

      applicationFirewall.enable = true;
    };

  system.primaryUser = "ben";

  nixpkgs.hostPlatform = "aarch64-darwin";

  system.stateVersion = 5;
}
