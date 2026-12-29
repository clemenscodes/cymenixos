{
  inputs,
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.virtualisation;
  tcfg = cfg.distroLab;
  inherit (config.modules.users) user;

  source_address = bus: slot: function: {
    inherit bus slot function;
    domain = 0;
  };

  mkUuid = s: let
    h = builtins.hashString "sha1" s;
  in
    lib.concatStringsSep "-" [
      (lib.substring 0 8 h)
      (lib.substring 8 4 h)
      (lib.substring 12 4 h)
      (lib.substring 16 4 h)
      (lib.substring 20 12 h)
    ];

  mkDisk = name:
    pkgs.writeShellApplication {
      name = "qemu-mkdisk-${name}";
      runtimeInputs = [pkgs.qemu];
      text = ''
        DISK_PATH="/var/lib/libvirt/images/${name}.qcow2"
        mkdir -p /var/lib/libvirt/images
        if [ ! -f "$DISK_PATH" ]; then
          qemu-img create -f qcow2 "$DISK_PATH" ${tcfg.diskSize}
          qemu-img info "$DISK_PATH"
        fi
      '';
    };

  mkOverlay = name: image:
    pkgs.writeShellApplication {
      name = "qemu-mkoverlay-${name}";
      runtimeInputs = [pkgs.qemu];
      text = ''
        OVERLAY="/var/lib/libvirt/images/${name}.qcow2"
        BACKING="${tcfg.isoDir}/${image}"
        mkdir -p /var/lib/libvirt/images
        if [ ! -e "$BACKING" ]; then
          echo "distroLab: image '${image}' for VM '${name}' is missing at $BACKING." >&2
          echo "distroLab: build it (nix build .#igrisConfigurations.<flavor>.disk) and symlink it there." >&2
          exit 0
        fi
        rm -f "$OVERLAY"
        qemu-img create -f qcow2 -F raw -b "$BACKING" "$OVERLAY"
        qemu-img info "$OVERLAY"
      '';
    };

  mkDomain = name: iso: variant: let
    isGpu = variant == "gpu";
    bootIso = variant == "install";
    vmName =
      if isGpu
      then name
      else "${name}-${variant}";

    base = {
      type = "kvm";
      name = vmName;
      uuid = mkUuid vmName;

      memory = {
        unit = "GiB";
        count = tcfg.memoryGiB;
      };
      currentMemory = {
        unit = "GiB";
        count = tcfg.memoryGiB;
      };

      memoryBacking = {
        source.type = "memfd";
        access.mode = "shared";
      };

      vcpu = {
        placement = "static";
        count = tcfg.vcpus;
      };

      iothreads = {count = 1;};

      os = {
        type = "hvm";
        arch = "x86_64";
        machine = "pc-q35-9.0";
        loader = {
          readonly = true;
          type = "pflash";
          path = "${pkgs.qemu}/share/qemu/edk2-x86_64-code.fd";
        };
        nvram = {
          template = "${pkgs.qemu}/share/qemu/edk2-i386-vars.fd";
          path = "/var/lib/libvirt/qemu/nvram/${name}_VARS.fd";
        };
        bootmenu.enable = true;
      };

      features = {
        acpi = {};
        apic = {};
      };

      cpu = {
        mode = "host-passthrough";
        check = "none";
        topology = {
          sockets = 1;
          dies = 1;
          cores = tcfg.vcpus;
          threads = 1;
        };
      };

      clock.offset = "utc";

      on_poweroff = "destroy";
      on_reboot = "restart";
      on_crash = "destroy";

      devices = {
        emulator = "/run/libvirt/nix-emulators/qemu-system-x86_64";

        disk =
          [
            {
              type = "file";
              device = "disk";
              driver = {
                name = "qemu";
                type = "qcow2";
                cache = "none";
                discard = "unmap";
                iothread = 1;
              };
              source.file = "/var/lib/libvirt/images/${name}.qcow2";
              target = {
                dev = "vda";
                bus = "virtio";
              };
              boot.order =
                if bootIso
                then 2
                else 1;
            }
          ]
          ++ lib.optional bootIso {
            type = "file";
            device = "cdrom";
            driver = {
              name = "qemu";
              type = "raw";
            };
            source = {
              file = "${tcfg.isoDir}/${iso}";
              startupPolicy = "optional";
            };
            target = {
              dev = "sda";
              bus = "sata";
            };
            readonly = true;
            boot.order = 1;
          };

        filesystem = [
          {
            type = "mount";
            accessmode = "passthrough";
            driver.type = "virtiofs";
            source.dir = tcfg.shareDir;
            target.dir = "share";
          }
        ];

        interface = {
          type = "network";
          model.type = "virtio";
          source.network = "default";
        };

        memballoon.model = "none";
      };
    };

    gpuExtra = {
      devices =
        base.devices
        // {
          hostdev = [
            {
              mode = "subsystem";
              type = "pci";
              managed = true;
              driver.name = "vfio";
              source.address = source_address 3 0 0;
              rom.bar = false;
            }
            {
              mode = "subsystem";
              type = "pci";
              managed = true;
              driver.name = "vfio";
              source.address = source_address 3 0 1;
            }
          ];
          video.model.type = "none";
          input = [
            {
              type = "evdev";
              source = {
                dev = tcfg.keyboard;
                grab = "all";
                grabToggle = tcfg.grabToggle;
                repeat = true;
              };
            }
            {
              type = "evdev";
              source.dev = tcfg.mouse;
            }
            {
              type = "mouse";
              bus = "usb";
            }
          ];
        };
    };

    spiceExtra = {
      devices =
        base.devices
        // {
          video.model.type = "virtio";
          sound.model = "ich9";
          graphics = [
            {
              type = "spice";
              autoport = true;
              listen = {
                type = "address";
                address = "127.0.0.1";
              };
              gl.enable = false;
            }
            {
              type = "vnc";
              port = -1;
              autoport = true;
              listen = {
                type = "address";
                address = "127.0.0.1";
              };
            }
          ];
          input = [
            {
              type = "mouse";
              bus = "virtio";
            }
            {
              type = "keyboard";
              bus = "virtio";
            }
          ];
          channel = [
            {
              type = "spicevmc";
              target = {
                type = "virtio";
                name = "com.redhat.spice.0";
              };
            }
          ];
        };
    };
  in {
    definition = inputs.nixvirt.lib.domain.writeXML (
      base
      // (
        if isGpu
        then gpuExtra
        else spiceExtra
      )
    );
  };

  installerDomains = lib.concatLists (
    lib.mapAttrsToList (name: iso: [
      (mkDomain name iso "install")
      (mkDomain name iso "setup")
      (mkDomain name iso "gpu")
    ])
    tcfg.distros
  );

  imageDomains = lib.mapAttrsToList (name: image: mkDomain name image "gpu") tcfg.images;

  domains = installerDomains ++ imageDomains;

  distrolab-release = pkgs.writeShellApplication {
    name = "distrolab-release";
    runtimeInputs = [pkgs.libvirt];
    text = ''
      for vm in ${lib.concatStringsSep " " (lib.attrNames tcfg.distros ++ lib.attrNames tcfg.images)}; do
        if virsh --connect qemu:///system domstate "$vm" 2>/dev/null | grep -q running; then
          echo "stopping $vm to release your keyboard/mouse..."
          virsh --connect qemu:///system destroy "$vm"
        fi
      done
    '';
  };

  gstViewPkgs = with pkgs.gst_all_1; [gstreamer gst-plugins-base gst-plugins-good];

  distrolab-view = pkgs.writeShellApplication {
    name = "distrolab-view";
    runtimeInputs = [pkgs.v4l-utils pkgs.libnotify pkgs.procps] ++ gstViewPkgs;
    text = ''
      export GST_PLUGIN_SYSTEM_PATH_1_0="${lib.makeSearchPath "lib/gstreamer-1.0" gstViewPkgs}"

      find_dev() {
        for d in /dev/video*; do
          if v4l2-ctl -d "$d" -D 2>/dev/null | grep -qi "sc0710"; then
            printf '%s' "$d"
            return 0
          fi
        done
        return 1
      }

      dev="$(find_dev || true)"
      if [ -z "$dev" ]; then
        msg="No Elgato (sc0710) capture device found — is a GPU VM running?"
        notify-send "distroLab View" "$msg" 2>/dev/null || true
        echo "$msg" >&2
        exit 1
      fi

      pkill -INT -f "alsasrc device=hw:CARD=sc0710" 2>/dev/null || true
      pkill -INT -f "v4l2src device=$dev" 2>/dev/null || true
      sleep 1

      audio_loop() {
        while true; do
          gst-launch-1.0 alsasrc device=hw:CARD=sc0710,DEV=0 '!' audioconvert '!' audioresample '!' pulsesink >/dev/null 2>&1 || true
          sleep 1
        done
      }
      audio_loop &
      audio_pid=$!

      gst-launch-1.0 v4l2src device="$dev" io-mode=mmap '!' glupload '!' glcolorconvert '!' glimagesink sync=false &
      video_pid=$!

      stop_video() {
        kill -INT "$video_pid" 2>/dev/null || true
        for _ in 1 2 3; do
          kill -0 "$video_pid" 2>/dev/null || return 0
          sleep 1
        done
        kill -TERM "$video_pid" 2>/dev/null || true
      }
      trap 'stop_video; kill "$audio_pid" 2>/dev/null || true; pkill -INT -f "alsasrc device=hw:CARD=sc0710" 2>/dev/null || true' EXIT

      no_signal=0
      while kill -0 "$video_pid" 2>/dev/null; do
        width="$(v4l2-ctl -d "$dev" --query-dv-timings 2>/dev/null | grep -i "active width" | grep -oE "[0-9]+" | head -1)" || true
        if [ "$width" = "0" ]; then
          no_signal=$((no_signal + 1))
          if [ "$no_signal" -ge 3 ]; then
            break
          fi
        elif [ -n "$width" ]; then
          no_signal=0
        fi
        sleep 1
      done
    '';
  };

  distrolab-view-desktop = pkgs.makeDesktopItem {
    name = "distrolab-view";
    desktopName = "distroLab View";
    comment = "Low-latency view of the GPU passthrough VM via the Elgato capture card";
    exec = lib.getExe distrolab-view;
    icon = "video-display";
    terminal = false;
    categories = ["System" "Utility"];
    keywords = ["vm" "vfio" "gpu" "elgato" "capture" "distrolab"];
  };

  mkdisks = lib.mapAttrsToList (name: _: mkDisk name) tcfg.distros;
  mkoverlays = lib.mapAttrsToList (name: image: mkOverlay name image) tcfg.images;
in {
  options = {
    modules = {
      virtualisation = {
        distroLab = {
          enable =
            lib.mkEnableOption "GPU-passthrough Linux distro VMs (install + GPU variants) for AppImage testing"
            // {default = false;};
          keyboard = lib.mkOption {
            type = lib.types.str;
            default = "/dev/input/xremap-kbd";
            description = "evdev keyboard passed to the GPU variants — the xremap virtual keyboard (the real source of keystrokes on this host).";
          };
          mouse = lib.mkOption {
            type = lib.types.str;
            default = "/dev/input/distrolab-mouse";
            description = "evdev mouse passed to the GPU variants — a stable udev symlink to the Razer pointer that follows it across wired (charging) and wireless (dongle) modes.";
          };
          grabToggle = lib.mkOption {
            type = lib.types.enum ["ctrl-ctrl" "alt-alt" "shift-shift" "meta-meta" "scrolllock" "ctrl-scrolllock"];
            default = "shift-shift";
            description = "Key combo that toggles the evdev keyboard+mouse grab between host and guest. shift-shift (both Shift keys) works on 60% boards that lack Right Ctrl.";
          };
          shareDir = lib.mkOption {
            type = lib.types.str;
            default = "/home/${user}/Public";
            description = "Host directory exposed to every guest over virtiofs (drop the AppImage here). Defaults to ~/Public, the same folder the Windows VM shares.";
          };
          isoDir = lib.mkOption {
            type = lib.types.str;
            default = "/home/${user}/Public/isos";
            description = "Host directory holding the installer ISOs referenced by the distros (XDG_ISO_DIR).";
          };
          memoryGiB = lib.mkOption {
            type = lib.types.int;
            default = 12;
            description = "RAM per test VM in GiB.";
          };
          vcpus = lib.mkOption {
            type = lib.types.int;
            default = 8;
            description = "vCPU count per test VM.";
          };
          diskSize = lib.mkOption {
            type = lib.types.str;
            default = "80G";
            description = "Per-distro qcow2 virtual size (sparse).";
          };
          distros = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = {
              cachyos = "cachyos.iso";
              bazzite = "bazzite.iso";
              nobara = "nobara.iso";
              mint = "mint.iso";
              ubuntu = "ubuntu.iso";
            };
            description = "Map of VM name -> installer ISO filename (inside isoDir).";
          };
          images = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = {};
            example = {igris = "igris.img";};
            description = ''
              Map of VM name -> bootable raw disk-image filename (inside isoDir),
              for image-based distros like igris that ship a ready-to-boot system
              and need no installer. Each entry gets one GPU-passthrough domain
              that boots the image live through a throwaway overlay (writes
              discarded, the base image untouched). Build the image with
              `nix build .#igrisConfigurations.<flavor>.disk` and symlink the
              result into isoDir under this filename. The image must be UEFI
              bootable (the lab boots OVMF), which the igris disk image is and the
              igris ISO is not.
            '';
          };
        };
      };
    };
  };

  config = lib.mkIf (cfg.enable && cfg.virt-manager.enable && tcfg.enable) {
    assertions = [
      {
        assertion = cfg.virt-manager.vfio.enable;
        message = "modules.virtualisation.distroLab requires modules.virtualisation.virt-manager.vfio.enable (the RTX 3080 must be vfio-bound for GPU passthrough).";
      }
      {
        assertion = lib.intersectLists (lib.attrNames tcfg.distros) (lib.attrNames tcfg.images) == [];
        message = "modules.virtualisation.distroLab: a VM name appears in both distros and images. Each name maps to one domain and one qcow2, so the names must be disjoint.";
      }
    ];

    environment.systemPackages = [distrolab-release distrolab-view distrolab-view-desktop];

    services.pipewire.wireplumber.extraConfig."99-distrolab-sc0710-raw" = {
      "monitor.alsa.rules" = [
        {
          matches = [{"device.name" = "alsa_card.pci-0000_06_00.0";}];
          actions.update-props."device.disabled" = true;
        }
      ];
    };

    services.udev.extraRules = ''
      SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="xremap", ENV{ID_INPUT_KEYBOARD}=="1", SYMLINK+="input/xremap-kbd"
      SUBSYSTEM=="input", KERNEL=="event*", ATTRS{idVendor}=="1532", ENV{ID_INPUT_MOUSE}=="1", SYMLINK+="input/distrolab-mouse"
    '';

    systemd.tmpfiles.rules = [
      "d ${tcfg.shareDir} 0755 ${user} ${user} -"
      "d ${tcfg.isoDir} 0755 ${user} ${user} -"
    ];

    systemd.services.libvirtd.preStart = lib.mkAfter (
      lib.concatMapStringsSep "\n" (s: lib.getExe s) (mkdisks ++ mkoverlays)
    );

    virtualisation.libvirt.connections."qemu:///system".domains = domains;
  };
}
