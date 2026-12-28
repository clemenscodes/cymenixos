{
  core,
  emulation,
  packages,
}:
let
  inherit (packages) lib stdenvNoCC;
  inherit (builtins) concatStringsSep;
  inherit (lib) recursiveUpdate;
  inherit (core) authentication permission;
  inherit (permission) resources;
  ballast = stdenvNoCC.mkDerivation {
    name = "rehearsal-ballast";
    dontUnpack = true;
    buildPhase = ''
      truncate --size 4G ballast
    '';
    installPhase = ''
      install -D --mode 0444 ballast "$out/share/rehearsal/ballast"
    '';
  };
  file_system_properties = {
    acltype = "posixacl";
    atime = "off";
    compression = "zstd";
    xattr = "sa";
  };
  zfs_settings.properties = {
    pool.ashift = "12";
    file_system = file_system_properties;
  };
  zfs_volume = mount_point: {
    filesystem = {
      adapter = "zfs";
      inherit mount_point;
    };
  };
  boot_subpool = {
    adapter = "zfs";
    name = "boot";
    adapters.zfs = zfs_settings // {
      compatibility = "grub";
    };
    volumes.boot = zfs_volume "/boot";
  };
  vault_subpool = {
    adapter = "zfs";
    name = "vault";
    adapters.zfs = zfs_settings;
    volumes = {
      nix = zfs_volume "/nix";
      persist = zfs_volume "/persist";
      root.filesystem = {
        adapter = "zfs";
        adapters.zfs.lifetime = "start";
      };
    };
  };
  system_pool = {
    adapter = "gpt";
    disks = [ "ssd" ];
    partitions = {
      efi = {
        position = 0;
        size = "2G";
        filesystem = {
          adapter = "vfat";
          mount_point = "/efi";
          options = [ "umask=0077" ];
        };
      };
      disk = {
        position = 1;
        subpool = {
          adapter = "lvm";
          name = "system";
          volumes = {
            files = {
              size = "4G";
              growth = {
                reserve = "1G";
                increment = "1G";
              };
              subpool = boot_subpool;
            };
            vault = {
              size = "64G";
              encryption = true;
              growth = {
                reserve = "20G";
                increment = "10G";
              };
              subpool = vault_subpool;
            };
          };
        };
      };
    };
  };
  data_pool = {
    adapter = "gpt";
    disks = [ "hdd" ];
    partitions.vault = {
      position = 1;
      encryption = true;
      subpool = {
        adapter = "zfs";
        name = "data";
        adapters.zfs = zfs_settings;
        volumes.files.filesystem = {
          adapter = "zfs";
          mount_point = "/mnt/data";
          owner = "owner";
        };
      };
    };
  };
  unlocking = {
    adapter = "cryptsetup";
    policy = authentication.conjunction [
      (authentication.factor "phrase")
      (authentication.factor "card")
    ];
    endpoint = {
      adapter = "dropbear";
      account = "owner";
      host_key_source = "/persist/etc/ssh/ssh_host_ed25519_key";
      host_key_store = "trusted_platform_module";
    };
    factors = {
      card = {
        adapter = "fido2";
        adapters.fido2 = {
          relying_party = "rehearsal";
          salt = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";
        };
      };
      phrase = {
        adapter = "passphrase";
        adapters.passphrase.passphrase = ./passphrase.age;
      };
    };
  };
  rehearsal_system = {
    platform.adapter = "linux";
    users = {
      adapter = "account_database";
      accounts.owner = { };
    };
    hardware = {
      processor.adapter = "amd";
      firmware.platform.adapter = "uefi";
      disks = {
        ssd.serial = "rehearsal-ssd";
        hdd.serial = "rehearsal-hdd";
      };
      network_interfaces.wired = {
        hardware_address = "52:54:00:00:00:01";
        wake = [ "magic_packet" ];
      };
    };
    startup.bootloader = {
      adapter = "grub_efi";
      adapters.grub_efi = {
        files.mount_point = "/boot";
        efi_system = {
          pool = "system";
          partition = "efi";
        };
      };
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "disk";
        volume = "root";
      };
      disks.adapter = "device";
      persistence = {
        adapter = "bind_mount";
        directories = [
          {
            mode = "0755";
            path = "/var/log";
          }
          {
            mode = "0755";
            path = "/usr/lib";
          }
        ];
        files = [
          { path = "/var/lib/cymenixos/packages.json"; }
        ];
        location = {
          pool = "system";
          partition = "disk";
          volume = "persist";
        };
      };
      pools = {
        system = system_pool;
        data = data_pool;
      };
      inherit unlocking;
    };
  };
  administration_role = permission.role "administration" [
    (permission.grant resources.machine_authority [ "act" ] {
      acknowledgement = permission.acknowledgement.machine_authority;
    })
    (permission.grant resources.package_store
      [
        "use"
        "administer"
      ]
      {
        acknowledgement = permission.acknowledgement.machine_authority;
      }
    )
  ];
  u2f_mapping = concatStringsSep "," [
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
    "BAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
    "es256"
    "+presence"
  ];
  console_flavor = recursiveUpdate emulation.console_flavor {
    startup.initramfs.adapters.cpio.modules = {
      demand = [
        "xhci_pci"
        "ahci"
        "nvme"
        "8139cp"
        "8139too"
        "usbhid"
        "hid_generic"
        "sd_mod"
      ];
      start = [ "dm_snapshot" ];
    };
    base.name_service.cache.adapter = "nsncd";
    identity.host_name.name = "rehearsal";
    network = {
      connection = {
        adapter = "networkmanager";
        ethernet.networks.wired.priority = 30;
        wifi.networks.home = {
          name = "home";
          passphrase = ./passphrase.age;
          cable_precedence = true;
        };
      };
      names.discovery = {
        adapter = "avahi";
        publications = [ "addresses" ];
      };
      remote.shell = {
        adapter = "openssh";
        host_key.file = "/persist/etc/ssh/ssh_host_ed25519_key";
        adapters.openssh.private_host_key = ./ssh_host_ed25519.age;
        authorized_keys.owner = [ emulation.deploy_rehearsal.access_public_key ];
      };
    };
    security = {
      secrets.adapter = [ "age" ];
      authentication.methods.u2f = {
        adapter = "u2f";
        adapters.u2f.registrations = [
          {
            account = "owner";
            mappings = [ u2f_mapping ];
          }
        ];
      };
      authorization = {
        adapter = "polkit";
        accounts.owner.roles = [ administration_role ];
      };
      privilege_elevation.adapter = [ "sudo" ];
      tokens = {
        hardware_token.adapter = [ "yubikey" ];
        smart_card.adapter = "pcscd";
      };
      trusted_platform_module.adapter = "tpm2_tss";
    };
    services.message_bus.adapter = "dbus";
    package_store.adapter = "nix";
  };
  rehearsal_configuration = flavor: {
    system = rehearsal_system;
    flavors = {
      default_flavor = "console";
      console = flavor;
    };
  };
  ballast_flavor = recursiveUpdate console_flavor {
    base.userland.programs = [ ballast ];
  };
  checks = emulation.machine_check {
    configuration = rehearsal_configuration ballast_flavor;
    scenario = {
      report_tag = "deploy_rehearsal";
      deploy_rehearsal = {
        old_configuration = rehearsal_configuration console_flavor;
        memory = "3072";
      };
    };
  };
in
checks.deploy_rehearsal
