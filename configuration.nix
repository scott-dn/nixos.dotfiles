{ config, pkgs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest; # Use latest kernel.

  # Swap: zswap (compressed RAM cache in front of the disk swap file; cold
  # pages are evicted to disk). Total swap = 16 GiB file. Don't combine with zram.
  boot.zswap = {
    enable = true;
    compressor = "lz4"; # fast; lower ratio than zstd
    maxPoolPercent = 25;
    shrinkerEnabled = true; # proactively write cold pages to the swap file
    # After the pool hits its limit, only accept new pages again once usage
    # drops below 90% of the limit (hysteresis, avoids thrashing at the edge).
    acceptThresholdPercent = 90;
    zpool = "zsmalloc";
  };
  zramSwap.enable = false; # explicit: zswap and zram shouldn't be combined

  # Persistent swap file, also the hibernation target.
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024; # MiB, set to >= RAM per machine so the hibernate image fits
    }
  ];

  # Resume: the (always-systemd) initrd finds the swap file via the
  # HibernateLocation EFI variable that systemd sets on hibernate, so no
  # resume_offset is needed on UEFI. Do NOT set boot.resumeDevice: its resume=
  # kernel param overrides the EFI variable and would then need resume_offset.

  systemd.sleep.settings.Sleep = {
    AllowSuspend = "yes";
    AllowHibernation = "yes";
    AllowSuspendThenHibernate = "yes";
    HibernateDelaySec = "30min"; # suspend-then-hibernate: hibernate after 30 min
  };

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.networkmanager.insertNameservers = [
    "8.8.8.8"
    "8.8.4.4"
  ];

  # Set your time zone.
  time.timeZone = "Asia/Ho_Chi_Minh";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.waylandFrontend = true;
    fcitx5.addons = with pkgs; [ qt6Packages.fcitx5-unikey ];
    fcitx5.settings = {
      globalOptions."Hotkey/TriggerKeys"."0" = "Alt+space"; # toggle input method (physical Ctrl+Space, lalt/lctl swapped)
      inputMethod = {
        # one input method group
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "unikey"; # start in Vietnamese
        };
        "Groups/0/Items/0".Name = "keyboard-us"; # plain English layout
        "Groups/0/Items/1".Name = "unikey"; # Vietnamese
        GroupOrder."0" = "Default"; # group list; only "Default"
      };
      addons.unikey.globalSection.InputMethod = "Telex"; # typing style
    };
  };

  # KDE Plasma
  services.xserver.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # Configure keymap in X11
  services.xserver = {
    autoRepeatDelay = 200; # ms
    autoRepeatInterval = 20; # 50Hz
  };
  services.xserver.xkb = {
    layout = "us";
    variant = "";
    options = "ctrl:swap_lalt_lctl_lwin,ctrl:nocaps";
  };
  console.useXkbConfig = true;

  # unifont comes from NixOS's default font set. Since 26.11 its Upper plane
  # covers emoji and outranks Noto Color Emoji in fontconfig fallback, so
  # terminals draw monochrome bitmap glyphs. Prefer Noto and reject unifont.
  fonts.fontconfig.defaultFonts.emoji = [ "Noto Color Emoji" ];
  fonts.fontconfig.localConf = ''
    <selectfont>
      <rejectfont>
        <glob>*/unifont*</glob>
      </rejectfont>
    </selectfont>
  '';

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."scott-dang" = {
    isNormalUser = true;
    description = "Scott Dang";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    docker
    fastfetch
  ];

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = false;
    pinentryPackage = pkgs.pinentry-qt;
  };

  # Goodix 27c6:658c. fprintAuth off for login: sddm substacks it, and
  # pam_fprintd blocks password auth for 30s. sudo/kde-fingerprint keep it.
  services.fprintd.enable = true;
  security.pam.services.login.fprintAuth = false;

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; # Did you read the comment?

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General.Experimental = true; # optional: battery level reporting
  };

  boot.loader.systemd-boot.configurationLimit = 3;
  nix.gc = {
    automatic = true;
    dates = "weekly";
  };
  systemd.services.nix-gc.preStart = "${config.nix.package}/bin/nix-env -p /nix/var/nix/profiles/system --delete-generations +3";
}
