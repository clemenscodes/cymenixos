{
  inputs,
  pkgs,
  lib,
  ...
}: {
  config,
  system,
  ...
}: let
  cfg = config.modules;
  inherit (cfg.boot) biosSupport efiSupport libreboot device hibernation swapResumeOffset;
in {
  imports = [
    ./scripted-stage1
    (import ./impermanence {inherit inputs pkgs lib;})
    "${inputs.nixpkgs}/nixos/modules/profiles/qemu-guest.nix"
    "${inputs.nixpkgs}/nixos/modules/profiles/all-hardware.nix"
  ];
  options = {
    modules = {
      boot = {
        enable = lib.mkEnableOption "Enable bootloader" // {default = false;};
        biosSupport = lib.mkEnableOption "Enable BIOS support" // {default = false;};
        efiSupport = lib.mkEnableOption "Enable UEFI support" // {default = false;};
        libreboot = lib.mkEnableOption "Skip installing GRUB, merely generate menuentries to load via libreboots GRUB payload" // {default = false;};
        device = lib.mkOption {
          type = lib.types.str;
          description = "The device to install the bootloader to.";
          example = "/dev/vda";
          default = "nodev";
        };
        hibernation = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = ''
            Enable hibernation using swap. Do not enable this until you have installed the system onto a disk.
            Calculate the resume offset for btrfs swap on the installed disk using `btrfs inspect-internal map-swapfile -r /swap/swapfile`.
            Then set the option modules.boot.hibernation to true and modules.boot.swapResumeOffset to that value.
          '';
        };
        swapResumeOffset = lib.mkOption {
          type = lib.types.nullOr lib.types.int;
          default = null;
          example = 533760;
          description = "The result of running ${lib.getExe pkgs.btrfs-swap-resume-offset} on an installed system.";
        };
        cachyos = {
          enable = lib.mkEnableOption "Use CachyOS optimized kernel";
          variant = lib.mkOption {
            type = lib.types.str;
            default = "linuxPackages-cachyos-latest";
            example = "linuxPackages-cachyos-bore";
            description = ''
              CachyOS kernel variant to use. Each variant also has a -lto suffix
              for ThinLTO builds, and -x86_64-v2/-x86_64-v3/-x86_64-v4/-zen4
              suffixes for microarchitecture-optimised builds.

              Stable variants:
                linuxPackages-cachyos-latest      — latest stable CachyOS kernel
                linuxPackages-cachyos-lts         — long-term support kernel
                linuxPackages-cachyos-bore        — BORE scheduler (gaming/desktop)
                linuxPackages-cachyos-eevdf       — EEVDF scheduler
                linuxPackages-cachyos-bmq         — BMQ scheduler
                linuxPackages-cachyos-hardened    — hardened security kernel
                linuxPackages-cachyos-rt-bore     — real-time BORE kernel
                linuxPackages-cachyos-server      — server (EEVDF, 300Hz, no preempt)
                linuxPackages-cachyos-deckify     — Steam Deck / handheld optimised

              Bleeding edge:
                linuxPackages-cachyos-rc          — release candidate (7.0-rc3)
            '';
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.boot.enable) {
    environment = {
      persistence = {
        ${config.modules.boot.impermanence.persistPath} = {
          directories = ["/var/lib/efi"];
        };
      };
    };
    boot = {
      supportedFilesystems = lib.mkForce ["btrfs" "vfat" "reiserfs" "f2fs" "xfs" "ntfs" "cifs"];
      kernelModules = ["v4l2loopback"];
      kernelPackages = lib.mkDefault (
        if cfg.boot.cachyos.enable
        then pkgs.cachyosKernels.${cfg.boot.cachyos.variant}
        else pkgs.linuxPackages
      );
      kernelParams = lib.mkIf hibernation ["resume_offset=${builtins.toString swapResumeOffset}"];
      resumeDevice = lib.mkIf hibernation "/dev/disk/by-label/nixos";
      consoleLogLevel = lib.mkDefault 0;
      extraModulePackages = with config.boot.kernelPackages; [
        # v4l2loopback 0.15.4 ships generated lib/modules/<ver>/modules.alias
        # (and friends) that collide with the base kernel's modules tree when
        # NixOS aggregates extraModulePackages via buildEnv. Those index files
        # are regenerated during aggregation, so drop them from the output.
        (v4l2loopback.overrideAttrs (old: {
          postInstall =
            (old.postInstall or "")
            + ''
              rm -f "$out"/lib/modules/*/modules.*
            '';
        })).out
      ];
      extraModprobeConfig = ''
        options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
      '';
      initrd = {
        systemd = {
          enable = lib.mkForce false;
        };
        verbose = false;
        availableKernelModules = [
          "ohci_pci"
          "ohci_hcd"
          "ehci_pci"
          "ehci_hcd"
          "xhci_pci"
          "xhci_hcd"
          "uas"
          "usb_storage"
          "usbhid"
          "ahci"
          "nvme"
          "sr_mod"
          "aesni_intel"
          "cryptd"
        ];
      };
      kernel = {
        sysctl = {
          "kernel.yama.ptrace_scope" = 0;
        };
      };
      loader = {
        efi = {
          efiSysMountPoint =
            if (efiSupport && !cfg.disk.luks.yubikey)
            then "/boot/efi"
            else "/boot";
          canTouchEfiVariables = lib.mkForce false;
        };
        grub = {
          inherit efiSupport device;
          enable = lib.mkForce true;
          enableCryptodisk = true;
          copyKernels = true;
          efiInstallAsRemovable = efiSupport;
          gfxmodeBios = "1920x1080x32,1920x1080x24,1024x768x32,1024x768x24,auto";
          gfxmodeEfi = "1920x1080x32,1920x1080x24,1024x768x32,1024x768x24,auto";
          # The GRUB payload of Libreboot cannot hand Linux a working VGA text mode. With the
          # NixOS default "text" the top-level entry (the head sets gfxpayload, which a submenu
          # does not inherit) booted without a console: nothing of stage 1 on screen and a long
          # blank wait until i915 took over. Keep the graphics mode GRUB is in.
          gfxpayloadBios = lib.mkIf libreboot "keep";
          # The GRUB payload of Libreboot is built for coreboot: font and gfxterm are part of its
          # kernel and vbe does not exist there, so the insmod lines of the generated menu only
          # print "file not found" errors. The graphics work without them.
          extraInstallCommands = lib.mkIf libreboot ''
            ${pkgs.gnused}/bin/sed --in-place --regexp-extended \
              's/^([[:space:]]*)insmod (vbe|font|gfxterm)$/\1true/' /boot/grub/grub.cfg
          '';
          extraGrubInstallArgs = ["--modules=part_gpt btrfs luks2 cryptodisk gcry_rijndael gcry_sha256 gcry_sha512 pbkdf2 argon2"];
          extraFiles = {
            "grub/${pkgs.grub2.grubTarget}/argon2.mod" = lib.mkIf biosSupport "${pkgs.grub2}/lib/grub/${pkgs.grub2.grubTarget}/argon2.mod";
            "grub/${pkgs.grub2.grubTarget}/argon2.module" = lib.mkIf biosSupport "${pkgs.grub2}/lib/grub/${pkgs.grub2.grubTarget}/argon2.module";
            "grub/${pkgs.grub2_efi.grubTarget}/argon2.mod" = lib.mkIf efiSupport "${pkgs.grub2_efi}/lib/grub/${pkgs.grub2_efi.grubTarget}/argon2.mod";
            "grub/${pkgs.grub2_efi.grubTarget}/argon2.module" = lib.mkIf efiSupport "${pkgs.grub2_efi}/lib/grub/${pkgs.grub2_efi.grubTarget}/argon2.module";
          };
          mirroredBoots = lib.mkIf (!cfg.disk.luks.yubikey) (lib.mkForce [
            {
              path =
                if !cfg.disk.luks.yubikey && efiSupport
                then "/boot/efi"
                else "/boot";
              # Libreboot brings its own GRUB in the flash and only reads grub.cfg, so nothing is
              # installed to the disk ("nodev" writes the config alone). grub-install to the disk
              # failed there (no BIOS boot partition to embed into), and every switch reported
              # "Failed to install bootloader".
              devices =
                lib.optional (biosSupport && !libreboot) device
                ++ lib.optional (efiSupport || libreboot) "nodev";
              inherit (config.boot.loader.efi) efiSysMountPoint;
            }
          ]);
        };
      };
    };
    nix = {};
  };
}
