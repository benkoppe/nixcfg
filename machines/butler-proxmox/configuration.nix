{
  config,
  self,
  lib,
  modulesPath,
  pkgs,
  ...
}:
let
  tailscale = config.services.tailscale;
  t3Port = 3773;
in
{
  imports = with self.modules.nixos; [
    profiles_butler
    boot_limine

    dux-shell
    qmk-full
    sunshine
    rex

    "${modulesPath}/profiles/qemu-guest.nix"
    "${modulesPath}/virtualisation/qemu-guest-agent.nix"
  ];

  services.qemuGuest.enable = true;
  virtualisation.incus.agent.enable = true;

  # automatically grow root partition to match disk
  boot.growPartition = lib.mkDefault true;

  fileSystems."/".autoResize = true;

  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia.open = true;

  environment.systemPackages = with pkgs; [
    kdePackages.qtwayland
    qt5.qtwayland
  ];

  hjem.users.ben.imports = with self.modules.hjem; [
    profiles_full
    vesktop

    browse
    t3code
  ];

  hjem.users.ben.t3code.tailscalePort = t3Port;
  networking.firewall.interfaces.${tailscale.interfaceName}.allowedTCPPorts = [ t3Port ];

  users.users.ben.linger = true;
  users.users.ben.shell = pkgs.zsh;

  programs.zsh.enable = true;

  networking.interfaces.ens18.ipv4.routes = [
    {
      address = "10.1.0.0";
      prefixLength = 24;
      via = "10.0.1.1";
    }
    {
      address = "10.1.1.0";
      prefixLength = 24;
      via = "10.0.1.1";
    }
    {
      address = "10.2.0.0";
      prefixLength = 24;
      via = "10.0.1.1";
    }
  ];

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024; # MiB
    }
  ];

  hardware.bluetooth.enable = true;
  hardware.enableRedistributableFirmware = true;
}
