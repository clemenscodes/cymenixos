{ nixpkgs, ... }:
let
  inherit (builtins)
    any
    baseNameOf
    concatStringsSep
    elem
    match
    ;
  patched = import ../. { packages = nixpkgs; };
  kernel_patch_names = map (patch: patch.name) patched.linux.kernelPatches;
  video_driver_directories = [
    "/usr/lib/dri"
    "/usr/lib/dri"
    "/usr/lib32/dri"
    "/usr/lib/x86_64-linux-gnu/dri"
    "/usr/lib/i386-linux-gnu/dri"
  ];
  video_driver_flag = "-Ddriverdir=${concatStringsSep ":" video_driver_directories}";
  buffer_backend_flag = "-Dgbm-backends-path=/usr/lib/gbm";
  dispatch_flags = patched.vendor_neutral_dispatch.drvAttrs.NIX_CFLAGS_COMPILE;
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
  login_library_derivation = nixpkgs.systemdLibs.drvPath;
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
    name = "the loader of vulkan reads its configuration below /etc, never a path of NixOS";
    outcome = {
      driver_link = any (
        flag: match ".*/run/opengl-driver.*" flag != null
      ) patched.vulkan_loader.cmakeFlags;
      configuration = elem "-DSYSCONFDIR=/etc" patched.vulkan_loader.cmakeFlags;
    };
    expectation = {
      driver_link = false;
      configuration = true;
    };
  }
  {
    name = "the dispatch of GL finds its vendors and drivers at paths of the hierarchy alone";
    outcome = {
      vendor_directories = match ".*/run/opengl-driver.*" dispatch_flags;
      inherit (patched.vendor_neutral_dispatch) postFixup;
    };
    expectation = {
      vendor_directories = null;
      postFixup = "";
    };
  }
  {
    name = "the sandbox of the web engine binds the store and no path of NixOS";
    outcome = map (
      patch:
      match ".*-(fix-bubblewrap-paths|webkit-store-sandbox)[.]patch" (toString patch)
    ) patched.web_engine.patches;
    expectation = [
      null
      [ "webkit-store-sandbox" ]
    ];
  }
  {
    name = "mpv names no driver of NixOS in its runtime path";
    outcome = match ".*addDriverRunpath.*" patched.mpv-unwrapped.postFixup;
    expectation = null;
  }
  {
    name = "zsh, oh-my-zsh and neovim name the paths of the hierarchy in their text files";
    outcome =
      map
        (
          package:
          match ".*s[|]/run/current-system/sw/[|]/usr/[|]g.*" package.postFixup != null
        )
        [
          patched.zsh
          patched.oh-my-zsh
          patched.neovim-unwrapped
        ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "the drivers of video and compute are found at paths of the hierarchy";
    outcome = {
      dri =
        match ".*dridriverdir=/usr/lib/dri.*" patched.dri-pkgconfig-stub.text != null;
      video_acceleration = elem video_driver_flag patched.libva.mesonFlags;
      minimal_video_acceleration = elem video_driver_flag patched.libva-minimal.mesonFlags;
      buffers = elem buffer_backend_flag patched.libgbm.mesonFlags;
      video_decoding = elem "-Dmoduledir=/usr/lib/vdpau" patched.libvdpau.mesonFlags;
      compute = elem "--enable-custom-vendordir=/etc/OpenCL/vendors" patched.ocl-icd.configureFlags;
      plugins = any (
        flag: match ".*/run/current-system.*" flag != null
      ) patched.lilv.mesonFlags;
      runtime_path = match ".*addDriverRunpath.*" patched.ffmpeg.postFixup;
      passwords = patched.openssh.env.PATH_PASSWD_PROG or null;
    };
    expectation = {
      dri = true;
      video_acceleration = true;
      minimal_video_acceleration = true;
      buffers = true;
      video_decoding = true;
      compute = true;
      plugins = false;
      runtime_path = null;
      passwords = null;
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
      patched.login_pam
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
      linux_pam = map (flag_presence patched.login_pam) [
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
  {
    name =
      "the volume driver builds from the commit of its repository, "
      + "and a configuration builds it from another source";
    outcome = {
      inherit (patched.volume_driver.src) owner repo;
      local = (patched.volume_driver.override { source = "/volume-driver"; }).src;
    };
    expectation = {
      owner = "clemenscodes";
      repo = "volume-driver";
      local = "/volume-driver";
    };
  }
  {
    name =
      "the kernel resets a discrete AMD GPU before a kexec, "
      + "as the firmware resets it at a reboot";
    outcome = builtins.elem "amdgpu-kexec-reset" kernel_patch_names;
    expectation = true;
  }
  {
    name = "EfiFs is the release 1.13";
    outcome = patched.efifs.version;
    expectation = "1.13";
  }
]
