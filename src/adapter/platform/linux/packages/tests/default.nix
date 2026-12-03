{ packages, ... }:
let
  inherit (builtins)
    any
    baseNameOf
    concatStringsSep
    elem
    match
    ;
  patched = import ../. { inherit packages; };
  nixos_path = text: match ".*/run/(current-system|wrappers).*" text != null;
  libvirt_pattern = ".*/run/(wrappers|booted-system|libvirt/nix-[a-z]+).*";
  libvirt_path = text: match libvirt_pattern text != null;
  flag_text = concatStringsSep " ";
  elogind_tracking_presence =
    text: match ".*-Dsession_tracking=elogind.*" text != null;
  rule_presence =
    rule_name:
    match ".*/${rule_name}[.]rules.*" patched.device_mapper_rules.buildCommand
    != null;
  loader_cache_patch_presence =
    patch: baseNameOf patch == "dont-use-system-ld-so-cache.patch";
  login_manager_presence = package: elem patched.elogind package.buildInputs;
  seat_manager_derivation = patched.seatd.drvPath;
  seat_manager_presence =
    input: (input.drvPath or null) == seat_manager_derivation;
  backend_seat_manager_presence =
    input: any seat_manager_presence (input.buildInputs or [ ]);
  flag_presence = package: flag: elem flag package.mesonFlags;
  login_library_derivation = packages.systemdLibs.drvPath;
  login_library_presence =
    input: (input.drvPath or null) == login_library_derivation;
  state_directory_presence =
    text: match ".*s[|]/run/systemd[|]/run/elogind[|]g.*" text != null;
  seat_directory_presence =
    text: match ".*/run/systemd/seats/ /run/elogind/seats/.*" text != null;
in
[
  {
    name = "the patched packages name no path of NixOS in their flags";
    outcome = map nixos_path [
      (flag_text patched.polkit.mesonFlags)
      (flag_text patched.elogind.mesonFlags)
      (flag_text patched.networkmanager.mesonFlags)
      (flag_text patched.sudo.configureFlags)
    ];
    expectation = [
      false
      false
      false
      false
    ];
  }
  {
    name = "libvirt finds its helpers and its modules at paths of the FHS";
    outcome = map libvirt_path [
      patched.libvirt.preConfigure
      patched.libvirt.postInstall
    ];
    expectation = [
      false
      false
    ];
  }
  {
    name = "polkit finds the sessions of the platform through elogind";
    outcome = elogind_tracking_presence (flag_text patched.polkit.mesonFlags);
    expectation = true;
  }
  {
    name = "the loader of the generation reads the cache of the libraries";
    outcome = any loader_cache_patch_presence patched.glibc_loader.patches;
    expectation = false;
  }
  {
    name = "discord names the drivers of the hierarchy and no path of NixOS";
    outcome = {
      driver_link = match ".*/run/opengl-driver.*" patched.discord.installPhase;
      vulkan = match ".*/usr/share/vulkan/icd.d.*" patched.discord.installPhase;
    };
    expectation = {
      driver_link = null;
      vulkan = [ ];
    };
  }
  {
    name = "discord runs without the environment of bubblewrap";
    outcome = patched.discord ? fhsenv;
    expectation = false;
  }
  {
    name = "the rules of the device mapper leave out the activation through systemd";
    outcome = map rule_presence [
      "10-dm"
      "11-dm-lvm"
      "13-dm-disk"
      "95-dm-notify"
      "69-dm-lvm"
    ];
    expectation = [
      true
      true
      true
      true
      false
    ];
  }
  {
    name = "elogind keeps the state of the sessions below /run/elogind";
    outcome = state_directory_presence patched.elogind.postPatch;
    expectation = true;
  }
  {
    name = "every reader of the sessions links the elogind of the platform";
    outcome = map login_manager_presence [
      patched.polkit
      patched.linux-pam
      patched.seatd
      patched.wireplumber
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name = "the readers of the sessions are built for elogind";
    outcome = {
      linux_pam = map (flag_presence patched.linux-pam) [
        "-Dlogind=disabled"
        "-Delogind=enabled"
      ];
      seatd = flag_presence patched.seatd "-Dlibseat-logind=elogind";
      wireplumber = map (flag_presence patched.wireplumber) [
        "-Dsystemd=disabled"
        "-Delogind=enabled"
      ];
    };
    expectation = {
      linux_pam = [
        true
        true
      ];
      seatd = true;
      wireplumber = [
        true
        true
      ];
    };
  }
  {
    name = "the compositors open their devices through the seats of elogind";
    outcome = {
      weston = any seat_manager_presence patched.weston.buildInputs;
      hyprland = any backend_seat_manager_presence patched.hyprland.buildInputs;
    };
    expectation = {
      weston = true;
      hyprland = true;
    };
  }
  {
    name = "Hyprland links no libsystemd beside the elogind of its seat";
    outcome = any login_library_presence patched.hyprland.buildInputs;
    expectation = false;
  }
  {
    name = "NetworkManager finds the seats of elogind below /run/elogind";
    outcome = seat_directory_presence patched.networkmanager.postPatch;
    expectation = true;
  }
]
