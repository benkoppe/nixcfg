{
  self,
  pkgs,
  config,
  ...
}:
{
  imports = with self.modules.nixos; [
    basics
    zfs-encrypt
    boot_limine
    proxmox
    incus
    tailgate
    copyparty
    zabbix-agent

    self.inputs.vgpu4nixos.nixosModules.host
    # self.inputs.nixos-vfio.nixosModules.vfio

    ./microvms.nix
  ];

  my.tailgate.routes = [
    "10.1.0.0/24"
    "10.1.1.0/24"
  ];

  programs.ssh.startAgent = true;

  services.vnstat.enable = true;

  clan.core.vars.generators.zfs-encrypt-tank0 = {
    files.password = {
      secret = true;
      neededFor = "partitioning";
    };
    script = ''
      openssl rand -hex 48 > $out/password
    '';
    runtimeInputs = with pkgs; [
      openssl
    ];
  };

  users.users.ben.extraGroups = [ "libvirtd" ];
  environment.systemPackages = with pkgs; [
    dnsmasq
  ];
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  my.proxmox = {
    id = 1;
    network = {
      subnet = "10.1.1";
      externalInterface = "eno1";
    };
  };

  virtualisation.incus.preseed.storage_pools = [
    {
      name = "local";
      driver = "zfs";

      config = {
        source = "tank0/data/incus";
      };
    }
  ];

  my.networking.lan = {
    enable = true;
    interface = "eno1";
    address = "192.168.1.101";
  };

  clan.core.vars.generators.dray-ups-primary-password = {
    files.value.secret = true;
    script = "openssl rand -base64 48 > $out/value";
    runtimeInputs = with pkgs; [
      openssl
    ];
    share = true;
  };

  power.ups = {
    enable = true;
    mode = "standalone";

    ups."apc-backups-rs-500" = {
      driver = "usbhid-ups";
      port = "auto";
      description = "APC Back-UPS RS 500";

      directives = [
        "vendorid = 051d"
        "productid = 0002"
        "serial = BB0751011423"

        # Ignore the UPS's potentially late LB flag and preserve shutdown time.
        "ignorelb"
        "override.battery.charge.low = 30"
        "override.battery.runtime.low = 600"
      ];
    };

    users.primary-client = {
      passwordFile = config.clan.core.vars.generators.dray-ups-primary-password.files.value.path;
      upsmon = "primary";
    };

    upsmon.monitor."apc-backups-rs-500" = {
      user = "primary-client";
      type = "primary";
    };
  };

  # hardware.graphics.enable = true;
  # services.xserver.videoDrivers = [ "nvidia" ];
  #
  # services.xserver.enable = true;
  # services.displayManager.sddm.enable = true;
  # services.displayManager.sddm.wayland.enable = true;
  # services.desktopManager.plasma6.enable = true;
  # environment.plasma6.excludePackages = with pkgs.kdePackages; [
  #   elisa
  #   khelpcenter
  #   krdp
  # ];

  hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.vgpu_18_0;

  hardware.nvidia.vgpu.patcher = {
    enable = true;
    options.extra = [
      "--spoof-devid"
    ];
    copyVGPUProfiles = {
      "1BB0:0000" = "1EB8:0";
    };
    profileOverrides = {
      # nvidia-232
      #   Available instances: 4
      #   Device API: vfio-pci
      #   Name: GRID T4-4Q
      #   Description: num_heads=4, frl_config=60, framebuffer=4096M, max_resolution=7680x4320, max_instance=4
      "232" = {
        heads = 1;
        enableCuda = true;
        display.width = 1920;
        display.height = 1080;
        framerateLimit = 144;
      };
    };
  };

  # virtualisation.vfio = {
  #   enable = true;
  #   IOMMUType = "intel";
  #   devices = [
  #     "10de:1bb0" # Quadro P5000 GPU
  #     "10de:10f0" # HDMI/DP audio
  #   ];
  #   # blacklistNvidia = true;
  #   # disableEFIfb = true;
  # };
  boot.blacklistedKernelModules = [
    "nouveau"
    "nvidiafb"
    "rivafb"
    "rivatv"
  ];
  boot.initrd.kernelModules = [
    # "nvidia" # replace or remove with your device's driver as needed
  ];
  boot.kernelParams = [
    "intel_iommu=on"
    "nouveau.modeset=0"
    # "vfio-pci.ids=10de:1bb0,10de:10f0"
  ];

  nixpkgs.config.packageOverrides = pkgs: {
    stable = import self.inputs.nixpkgs-stable {
      inherit (config.nixpkgs) config;
      inherit (pkgs) system;
      overlays = [
        config.boot.kernelPackages.nvidiaPackages.vgpuNixpkgsOverlay
      ];
    };
  };

  boot.kernelPackages = pkgs.linuxPackages_6_6;

  programs.mdevctl.enable = true;
}
