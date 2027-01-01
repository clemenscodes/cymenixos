{
  inputs,
  lib,
  ...
}: {
  config,
  system,
  ...
}: let
  cfg = config.modules.gaming;
  inherit (config.modules.boot.impermanence) persistPath;
  inherit (config.modules.users) name user;
  pkgs = import inputs.nixpkgs {
    inherit system;
    config = {
      allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) [
          "easyanticheat-eos"
          "epic-games-launcher"
          "nvidia-persistenced"
          "nvidia-settings"
          "nvidia-x11"
        ];
    };
  };
  games = ../../../src/adapter/flavors/applications/games;
  antiCheat = pkgs.callPackage (games + "/anti_cheat/easy_anti_cheat/program") {};
  launcher = pkgs.callPackage (games + "/launchers/epic_games_launcher/package") {
    vendor_neutral_dispatch = pkgs.libglvnd;
    vulkan_loader = pkgs.vulkan-loader;
    web_engine = pkgs.webkitgtk_4_1;
    graphics_driver_directories = ["/run/opengl-driver/lib"];
  };
  menus = import ./settings-menus.nix {inherit lib;};
  declaration = {
    inherit (cfg.fortnite.account) client;
    settings = lib.getAttrs (lib.attrNames menus) cfg.fortnite;
    keyBindings =
      lib.mapAttrs (
        _: commandBinds: let
          keys = map (bind: bind.key) commandBinds;
        in
          if lib.length keys == 1
          then lib.head keys
          else keys
      )
      (lib.groupBy (bind: bind.command) cfg.fortnite.binds);
  };
  mouseAccess = pkgs.writeTextFile {
    name = "razer-mouse-access";
    destination = "/etc/udev/rules.d/70-razer-mouse.rules";
    text = ''
      SUBSYSTEM=="hidraw", DEVPATH=="*:1.0/0003:1532:00C[01].*", TAG+="uaccess"
    '';
  };
  desktopEntry = pkgs.callPackage ./desktop-entry.nix {inherit launcher;};
  graphics = pkgs.callPackage ./graphics.nix {};
  bootInstallation = pkgs.callPackage ./boot-installation.nix {
    inherit entryNumber previousEntryNumber;
    certificates = pkgs.callPackage ./certificate-files.nix {};
    efiMountPoint = config.boot.loader.efi.efiSysMountPoint;
    loader = pkgs.callPackage ./loader.nix {};
    signature = pkgs.callPackage ./signature.nix {};
  };
  keyEnrollment =
    import ../../../src/adapter/system/startup/bootloader/grub/menu/enrollment {
      packages = pkgs;
      process.invocation = program: arguments: lib.escapeShellArgs ([program] ++ arguments);
    } {
      certificates = map (name: "${./certificates}/${name}.pem") ["matcha_db" "sequwitie_db" "cachyos_eac_ca"];
      digests = cfg.fortnite.secureBoot.driverDigests;
      exchange_keys = map (key: "${key}") cfg.fortnite.secureBoot.exchangeKeys;
      platform_key = "${cfg.fortnite.secureBoot.platformKey}";
      platform_update = "${cfg.fortnite.secureBoot.platformUpdate}";
      efi_loader = "${config.boot.loader.efi.efiSysMountPoint}/EFI/BOOT/BOOTX64.EFI";
    };
  enrollmentReason = "/run/key-enrollment/reason";
  enrollmentProgram = pkgs.callPackage ./key-enrollment.nix {
    startEntry = entryNumber;
    invocation = lib.concatStrings keyEnrollment.invocations;
    markFile = "${persistPath}/var/lib/key-enrollment/restart";
    reasonFile = enrollmentReason;
    restart = "${config.systemd.package}/bin/systemctl --no-block reboot";
  };
  entryNumber = "ED00";
  previousEntryNumber = "ED01";
  attemptVariable = "/sys/firmware/efi/efivars/CymenixOSBootNext-6c2f5d1e-8a3b-4c7d-9e2f-1a5b7c9d3e4f";
  machineOverride = lib.mkOverride 40;
  unsignedModules = ["kvmfr" "razeraccessory" "razerkbd" "razerkraken" "razermouse"];
  storage = pkgs.callPackage ./storage.nix {};
  kernelPackages = pkgs.callPackage ./kernel.nix {inherit storage;};
  kernelParameters = import ./kernel-parameters.nix {inherit lib;} {
    machineParameters = config.boot.kernelParams;
    entryParameters = [
      "loglevel=4"
      "lockdown=integrity"
      "iommu.passthrough=0"
      "intel_iommu=on"
      "lsm=landlock,lockdown,yama,integrity,bpf"
      "module.sig_enforce=1"
      "sysctl.kernel.kexec_load_disabled=1"
      "nvidia-drm.modeset=1"
      "nvidia-drm.fbdev=1"
    ];
    droppedNames = [
      "amd_iommu"
      "hugepagesz"
      "iommu"
      "kvmfr.static_size_mb"
      "transparent_hugepage"
      "vfio_iommu_type1.dma_entry_limit"
    ];
  };
  moduleCertificates = pkgs.callPackage ./module-certificates.nix {
    moduleTrees = [kernelPackages.kernel graphics.open];
  };
in {
  options = {
    modules = {
      gaming = {
        fortnite = lib.recursiveUpdate menus {
          enable = lib.mkEnableOption "Enable a specialisation for Fortnite with Easy Anti-Cheat v2" // {default = false;};
          account = {
            enable = lib.mkEnableOption "Write the declared settings of the machine at every switch, and those of the account of Epic Games on request" // {default = false;};
            program = lib.mkOption {
              type = lib.types.package;
              description = "The program that writes the declaration with `settings apply`, and to the account with `--sign-in`.";
            };
            client = {
              id = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "The client with which the program signs in to the account of Epic Games.";
              };
              secret = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "The published secret of that client, no secret of the owner.";
              };
            };
          };
          binds = lib.mkOption {
            type = lib.types.listOf (
              lib.types.submodule {
                options = {
                  key = lib.mkOption {type = lib.types.str;};
                  command = lib.mkOption {type = lib.types.str;};
                };
              }
            );
            default = [];
            description = "Key bindings of Battle Royale, by the names of the game. A command listed twice has two keys, the most that the game allows.";
            example = [
              {
                key = "ThumbMouseButton2";
                command = "HotbarKeyF1";
              }
            ];
          };
          secureBoot = {
            enable = lib.mkEnableOption "Write the owner's keys of Secure Boot while the firmware is in Setup Mode" // {default = false;};
            driverDigests = lib.mkOption {
              type = lib.types.listOf (lib.types.strMatching "[0-9a-f]{64}");
              default = [];
            };
            exchangeKeys = lib.mkOption {
              type = lib.types.listOf lib.types.path;
            };
            platformKey = lib.mkOption {
              type = lib.types.path;
            };
            platformUpdate = lib.mkOption {
              type = lib.types.path;
            };
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.fortnite.enable) {
    home-manager = lib.mkIf config.modules.home-manager.enable {
      users = {
        ${user} = {
          wayland.windowManager.hyprland.extraConfig = ''
            hl.window_rule({ match = { class = "^(fortniteclient-win64-shipping.exe)$" }, no_shortcuts_inhibit = true })
          '';
          xdg = lib.mkIf cfg.fortnite.account.enable {
            configFile = {
              "fortnite/settings.json" = {
                text = builtins.toJSON declaration;
              };
            };
          };
          home = lib.mkIf cfg.fortnite.account.enable {
            packages = [cfg.fortnite.account.program];
            activation = {
              fortniteSettings = inputs.home-manager.lib.hm.dag.entryAfter ["linkGeneration"] ''
                case "$(${config.systemd.package}/bin/systemctl is-system-running || true)" in
                  running | degraded)
                    run ${pkgs.coreutils}/bin/timeout 30 ${lib.getExe cfg.fortnite.account.program} settings apply || true
                    ;;
                esac
              '';
            };
          };
        };
      };
    };
    environment = {
      persistence = {
        ${persistPath} = {
          users = {
            ${name} = {
              directories = [
                ".local/share/com.epicgames.eglv2"
                ".local/state/fortnite"
              ];
            };
          };
        };
      };
    };
    services = {
      udev = {
        packages = lib.optional (cfg.fortnite.mouse.resolution != null) mouseAccess;
      };
    };
    boot = {
      loader = {
        grub = {
          efiInstallAsRemovable = lib.mkForce false;
          extraPerEntryConfig = ''
            if [ "$chosen" = "NixOS - Fortnite" ]; then bootnext ${entryNumber}; fi
          '';
          extraInstallCommands = ''
            ${lib.getExe bootInstallation} "$1"
          '';
        };
      };
    };
    systemd = lib.mkIf cfg.fortnite.secureBoot.enable {
      services = {
        key-enrollment = {
          description = "Write the owner's keys of Secure Boot while the firmware is in Setup Mode";
          wantedBy = ["multi-user.target"];
          before = ["display-manager.service" "greetd.service" "getty@tty1.service"];
          unitConfig = {
            RequiresMountsFor = [config.boot.loader.efi.efiSysMountPoint persistPath];
          };
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.getExe enrollmentProgram;
            StandardOutput = "journal+console";
            StandardError = "journal+console";
          };
        };
      };
      user = {
        services = {
          key-enrollment-notice = {
            description = "Show why the keys of Secure Boot were not written or the machine did not restart";
            wantedBy = ["graphical-session.target"];
            after = ["graphical-session.target"];
            unitConfig = {
              ConditionPathExists = enrollmentReason;
            };
            serviceConfig = {
              Type = "oneshot";
            };
            script = ''
              ${pkgs.libnotify}/bin/notify-send --urgency=critical --expire-time=0 "Secure Boot" "$(cat ${enrollmentReason})"
            '';
          };
        };
      };
    };
    specialisation = {
      fortnite = {
        configuration = {
          modules = {
            disk = {
              zpool = {
                zfsPackage = machineOverride storage;
              };
            };
          };
          boot = {
            loader = {
              grub = {
                configurationName = "Fortnite";
              };
            };
            kernelPackages = machineOverride kernelPackages;
            extraModulePackages = machineOverride [graphics.open moduleCertificates];
            kernelModules = machineOverride (lib.subtractLists unsignedModules config.boot.kernelModules);
            kernelParams = machineOverride kernelParameters;
            initrd = {
              allowMissingModules = true;
              kernelModules = machineOverride ["btrfs" "dm_mod" "dm-snapshot" "nls_cp437" "nls_iso8859-1" "usbhid" "vfat"];
            };
          };
          hardware = {
            nvidia = {
              open = machineOverride true;
              package = machineOverride graphics;
            };
            openrazer = {
              enable = machineOverride false;
            };
          };
          environment = {
            ldso = machineOverride "${pkgs.glibc}/lib/ld-linux-x86-64.so.2";
            systemPackages = [launcher desktopEntry];
          };
          programs = {
            nix-ld = {
              enable = machineOverride false;
            };
          };
          systemd = {
            sockets = {
              easyanticheat_eos = {
                description = "Easy Anti-Cheat (Epic Online Services)";
                wantedBy = ["sockets.target"];
                socketConfig = {
                  ListenSequentialPacket = "@easyanticheat_eos";
                };
              };
            };
            services = {
              fortnite-start-confirmation = {
                description = "Tell GRUB that the firmware started Fortnite";
                wantedBy = ["multi-user.target"];
                unitConfig = {
                  ConditionPathExists = attemptVariable;
                };
                serviceConfig = {
                  Type = "oneshot";
                };
                script = ''
                  ${pkgs.e2fsprogs}/bin/chattr -i ${attemptVariable}
                  rm ${attemptVariable}
                '';
              };
              easyanticheat_eos = {
                description = "Easy Anti-Cheat (Epic Online Services)";
                requires = ["easyanticheat_eos.socket"];
                startLimitIntervalSec = 10;
                startLimitBurst = 20;
                environment = {
                  EAC_MODE_SERVICE = "1";
                  LD_LIBRARY_PATH = lib.makeLibraryPath [pkgs.stdenv.cc.cc.lib pkgs.systemdLibs];
                };
                preStart = ''
                  install --directory --mode=0755 /var/lib/easyanticheat_eos/authorizedusers
                  touch "/var/lib/easyanticheat_eos/authorizedusers/$(id --user ${user})"
                '';
                serviceConfig = {
                  ExecStart = "/usr/local/bin/easyanticheat_eos";
                  Type = "notify";
                  NotifyAccess = "main";
                  NonBlocking = true;
                  TimeoutStartSec = 10;
                };
              };
            };
            tmpfiles = {
              rules = [
                "d /usr/local/bin 0755 root root -"
                "L+ /usr/local/bin/easyanticheat_eos - - - - ${lib.getExe antiCheat}"
              ];
            };
          };
        };
      };
    };
  };
}
