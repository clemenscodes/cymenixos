{ packages }:
let
  inherit (builtins)
    elem
    filter
    listToAttrs
    intersectAttrs
    match
    replaceStrings
    ;
  inherit (packages.lib) concatMapStrings makeOverridable;
  inherit (packages)
    accountsservice
    addDriverRunpath
    aquamarine
    bluez
    brightnessctl
    brltty
    buildVscode
    callPackage
    cef-binary
    crun
    dbus
    discord
    drbd
    dri-pkgconfig-stub
    elogind
    eudev
    ffmpeg
    ffmpeg-headless
    freerdp
    grub2
    grub2_efi
    gvfs
    gcr_4
    gjs
    glibc
    gtkmm4
    hypridle
    hyprland
    hyprlock
    ibus
    kdePackages
    libcanberra
    libei
    libgbm
    libglvnd
    libgudev
    libnma
    libnvme
    libsecret
    libva
    libva-minimal
    libvdpau
    libvirt
    libxkbcommon
    lilv
    linux
    linux-pam
    lvm2
    lxc
    mesa
    mpd
    mpv-unwrapped
    msmtp
    neovim-unwrapped
    networkmanager
    networkmanagerapplet
    newScope
    nfs-utils
    nix
    ocl-icd
    oh-my-zsh
    openssh
    podman
    polkit
    pythonPackagesExtensions
    qt6
    qt6Packages
    rtkit
    runCommand
    samba
    sdbus-cpp_2
    sdl3
    seatd
    speechd
    sudo
    udisks
    umockdev
    vlc
    vulkan-loader
    webkitgtk_4_1
    weechat-unwrapped
    weston
    wireplumber
    xdg-desktop-portal
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-termfilechooser
    xkbcomp
    xkeyboard_config
    yubikey-touch-detector
    xwayland
    zfs
    zsh
    ;
  test_server_absence = input: (input.pname or "") != "xvfb";
  keysym_library = libxkbcommon.overrideAttrs (previous: {
    nativeBuildInputs = filter test_server_absence previous.nativeBuildInputs;
    doCheck = false;
  });
  keysym_compiler = xkbcomp.overrideAttrs (previous: {
    patches = (previous.patches or [ ]) ++ [ ./foreign_code/xkbcomp-keysyms.patch ];
    buildInputs = previous.buildInputs ++ [ keysym_library ];
  });
  keymap_data = xkeyboard_config.overrideAttrs (previous: {
    patches = (previous.patches or [ ]) ++ [
      ./foreign_code/xkeyboard-config-function-keys.patch
    ];
  });
  loader_cache_patch_absence =
    patch: baseNameOf patch != "dont-use-system-ld-so-cache.patch";
  hierarchy_paths =
    replaceStrings
      [
        "/run/current-system/sw/share"
        "/run/current-system/sw/bin/"
        "/run/current-system/firmware"
        "/run/wrappers/bin/unix_chkpwd"
        "/run/wrappers/bin/sendmail"
        "/run/wrappers/bin/polkit-agent-helper-1"
        "/run/wrappers/bin/qemu-bridge-helper"
        "/run/libvirt/nix-helpers/qemu-pr-helper"
        "/run/libvirt/nix-emulators/libvirt_lxc"
        "/run/libvirt/nix-emulators"
        "/run/booted-system/kernel-modules/lib/modules"
        "\"/run/wrappers/bin/"
      ]
      [
        "/usr/share"
        "/usr/bin/"
        "/usr/lib/firmware"
        "/usr/bin/unix_chkpwd"
        "/usr/bin/sendmail"
        "/usr/lib/polkit-1/polkit-agent-helper-1"
        "/usr/libexec/qemu-bridge-helper"
        "/usr/bin/qemu-pr-helper"
        "/usr/libexec/libvirt_lxc"
        "/usr/bin"
        "/usr/lib/modules"
        "\"/usr/lib/polkit-1/"
      ];
  inherit (addDriverRunpath) driverLink;
  hierarchy_drivers = mesa // {
    driverLink = "/usr";
  };
  driver_runpath_absence = previous: {
    postFixup =
      replaceStrings
        [
          "addDriverRunpath ${placeholder "lib"}/lib/libavcodec.so\n"
          "addDriverRunpath ${placeholder "lib"}/lib/libavutil.so\n"
        ]
        [ "" "" ]
        previous.postFixup;
  };
  text_hierarchy_paths = ''
    while IFS= read -r text_file; do
      sed --in-place \
        --expression "s|/run/current-system/sw/|/usr/|g" \
        --expression "s|/run/booted-system/kernel-modules/lib/modules|/usr/lib/modules|g" \
        --expression "s|/run/current-system/kernel-modules/lib/modules|/usr/lib/modules|g" \
        --expression "s|/run/wrappers/bin/|/usr/bin/|g" \
        "$text_file"
    done < <(
      grep --recursive --files-with-matches --binary-files=without-match \
        --extended-regexp "/run/(current-system|booted-system|wrappers)/" "$out"
    )
  '';
  text_path_fixup = previous: {
    postFixup = (previous.postFixup or "") + text_hierarchy_paths;
  };
  bubblewrap_patch_absence =
    patch: match ".*-fix-bubblewrap-paths[.]patch" (toString patch) == null;
  store_sandbox_patch =
    packages.replaceVars ./foreign_code/webkit-store-sandbox.patch
      {
        inherit (builtins) storeDir;
      };
  configuration_directory_flag =
    flag:
    if flag == "-DSYSCONFDIR=${driverLink}/share" then
      "-DSYSCONFDIR=/etc"
    else
      flag;
  driver_paths =
    replaceStrings
      [
        ":${driverLink}/lib"
        "${driverLink}/share"
      ]
      [
        ""
        "/usr/share"
      ];
  device_library_scope = newScope { systemdLibs = eudev; };
  plain_discord = discord.override {
    useFHSEnv = false;
    callPackage = device_library_scope;
  };
  device_mapper_rule_names = [
    "10-dm.rules"
    "11-dm-lvm.rules"
    "13-dm-disk.rules"
    "95-dm-notify.rules"
  ];
  rule_link = rule_name: ''
    ln --symbolic ${unit_free_device_mapper.out}/lib/udev/rules.d/${rule_name} "$rule_directory"
  '';
  state_directory_patch = ''
    grep --recursive --files-with-matches --fixed-strings --null \
      /run/systemd src \
      | xargs --null --no-run-if-empty sed --in-place "s|/run/systemd|/run/elogind|g"
  '';
  login_manager = elogind.overrideAttrs (previous: {
    mesonFlags = map hierarchy_paths previous.mesonFlags;
    postPatch = previous.postPatch + state_directory_patch;
  });
  compression_choice = _: login_manager;
  container_login_library = makeOverridable compression_choice { };
  seat_directory_patch = file: ''
    substituteInPlace ${file} \
      --replace-fail /run/systemd/seats/ /run/elogind/seats/
  '';
  elogind_feature_flag =
    replaceStrings
      [ "-Delogind=disabled" ]
      [ "-Delogind=enabled" ];
  seat_backend_flag =
    replaceStrings
      [ "-Dlibseat-logind=disabled" ]
      [ "-Dlibseat-logind=elogind" ];
  login_library_absence =
    input:
    match "(systemd-minimal-libs|absent-service-manager)-?.*" (input.name or "")
    == null;
  seat_manager =
    (seatd.override { systemdSupport = false; }).overrideAttrs
      (previous: {
        buildInputs = previous.buildInputs ++ [ login_manager ];
        mesonFlags = map seat_backend_flag previous.mesonFlags;
      });
  compositor_backend = aquamarine.override { seatd = seat_manager; };
  bus_library = sdbus-cpp_2.overrideAttrs (previous: {
    buildInputs = filter login_library_absence previous.buildInputs;
    propagatedBuildInputs =
      filter login_library_absence (previous.propagatedBuildInputs or [ ])
      ++ [ login_manager ];
    cmakeFlags = previous.cmakeFlags ++ [ "-DSDBUSCPP_SDBUS_LIB=elogind" ];
  });
  compositor_arguments = {
    withSystemd = false;
    aquamarine = compositor_backend;
    sdbus-cpp_2 = bus_library;
  };
  compositor = hyprland.override (
    intersectAttrs hyprland.override.__functionArgs compositor_arguments
  );
  compositor_path = replaceStrings [ "${hyprland}" ] [ "${compositor}" ];
  portal_exit_patch = ''
    substituteInPlace src/main.cpp \
      --replace-fail "g_pPortalManager->init();" \
        "g_pPortalManager->init(); static_cast<void>(g_pPortalManager.release());"
    substituteInPlace src/core/PortalManager.cpp \
      --replace-fail '"sleep 5 && kill -9 {}", m_iPID' \
        '"sleep 5 && if [ -d /proc/{0} ]; then kill -9 {0}; fi", m_iPID'
  '';
  network_file_system = nfs-utils.override { enableSystemd = false; };
  session_tracking_flag =
    replaceStrings
      [ "-Dsession_tracking=no" ]
      [ "-Dsession_tracking=elogind" ];
  network_feature_flags = [
    "-Dsuspend_resume=elogind"
    "-Dsession_tracking_consolekit=false"
    "-Dnm_cloud_setup=false"
  ];
  network_manager =
    (networkmanager.override {
      withSystemd = false;
      udev = eudev;
    }).overrideAttrs
      (previous: {
        mesonFlags =
          map hierarchy_paths (map session_tracking_flag previous.mesonFlags)
          ++ network_feature_flags;
        buildInputs = previous.buildInputs ++ [ login_manager ];
        postPatch =
          previous.postPatch + seat_directory_patch "src/core/nm-session-monitor.c";
      });
  network_library = libnma.override { networkmanager = network_manager; };
  service_manager_feature_flag =
    replaceStrings
      [ "-Dsystemd=enabled" ]
      [ "-Dsystemd=disabled" ];
  service_manager_flag_absence =
    flag: match "-Dsystemd_system_unit_dir=.*" flag == null;
  interface_fix = _: scope: {
    qtbase = scope.qtbase.override { systemdSupport = false; };
  };
  display_manager_fix = _: scope: {
    sddm-unwrapped = scope.sddm-unwrapped.override { systemdSupport = false; };
  };
  fixed_scope =
    fix: scope:
    scope.overrideScope fix
    // {
      override = arguments: fixed_scope fix (scope.override arguments);
    };
  login_library_patch = file: ''
    substituteInPlace ${file} --replace-fail libsystemd libelogind
  '';
  bus_provider_flag =
    replaceStrings
      [ "-Dsd-bus-provider=libsystemd" ]
      [ "-Dsd-bus-provider=libelogind" ];
  terminal_test_absence = _: python: {
    typer = python.typer.overridePythonAttrs { doCheck = false; };
    shtab = python.shtab.overridePythonAttrs { doCheck = false; };
    mss = python.mss.overridePythonAttrs { doCheck = false; };
  };
  web_engine_absence =
    input:
    !(elem (input.pname or "") [
      "qtwebengine"
      "qtwebview"
    ]);
  binding_engine_absence = _: python: {
    pyside6 = python.pyside6.overrideAttrs (previous: {
      buildInputs = filter web_engine_absence previous.buildInputs;
    });
  };
  login_dependency_patch = ''
    substituteInPlace meson.build \
      --replace-fail "dependency('libsystemd'" "dependency('libelogind'"
  '';
  absent_service_manager =
    runCommand "absent-service-manager" { meta.platforms = [ ]; }
      ''
        echo "absent-service-manager: the platform builds every package without systemd" >&2
        exit 1
      '';
  service_manager_directories =
    concatMapStrings (directory: " \"$output_path/${directory}\"")
      [
        "lib/systemd"
        "share/systemd"
        "etc/systemd"
        "lib/tmpfiles.d"
        "lib/sysusers.d"
        "lib/dracut"
      ];
  unit_removal = ''
    for output in $(getAllOutputNames); do
      output_path="''${!output}"
      rm --recursive --force${service_manager_directories}
    done
  '';
  unit_absence =
    package:
    package.overrideAttrs (
      previous:
      if previous.dontFixup or false then
        { installPhase = previous.installPhase + unit_removal; }
      else
        { postFixup = (previous.postFixup or "") + unit_removal; }
    );
  unit_names = [
    "auto-cpufreq"
    "brltty"
    "cryptsetup"
    "crun"
    "cups"
    "dconf"
    "drbd"
    "flatpak"
    "geoclue2"
    "glib-networking"
    "hplip"
    "hypridle"
    "hyprsunset"
    "libvirt"
    "linux-pam"
    "login_pam"
    "lvm2"
    "lxc"
    "mdadm"
    "modemmanager"
    "mpd-mpris"
    "nix"
    "openldap"
    "pcsclite"
    "podman"
    "polkit"
    "rdma-core"
    "rtkit"
    "thermald"
    "tinysparql"
    "udisks"
    "upower"
    "wireguard-tools"
    "wireplumber"
    "wpa_supplicant"
    "xdg-desktop-portal"
    "xdg-desktop-portal-gtk"
    "xdg-desktop-portal-hyprland"
    "xdg-user-dirs"
    "xfsprogs"
    "yubikey-touch-detector"
    "zfs"
  ];
  unit_free_device_mapper = unit_absence lvm2;
  kernel_patch_names = [
    "acpi-dsm-without-handle"
    "aspm-disable-without-control"
    "ata-quirk-information"
    "blacklist-duplicate-hash"
    "btintel-reset-method-absence"
    "smt-warning-with-smt-control"
  ];
  kernel_patch = name: {
    inherit name;
    patch = ./foreign_code + "/${name}.patch";
  };
  command_line_fix = _: scope: {
    nix-cli = unit_absence scope.nix-cli;
  };
  agent_fix = _: scope: {
    polkit-kde-agent-1 = unit_absence scope.polkit-kde-agent-1;
  };
  fixes = {
    systemd = absent_service_manager;
    brltty = brltty.override {
      systemdSupport = false;
      systemdMinimal = eudev;
    };
    nix = nix.overrideScope command_line_fix;
    systemdMinimal = absent_service_manager;
    systemdLibs = absent_service_manager;
    udev = eudev;
    umockdev = umockdev.override { systemdMinimal = eudev; };
    buildVscode = buildVscode.override { systemdLibs = eudev; };
    libei = (libei.override { systemdSupport = false; }).overrideAttrs (previous: {
      buildInputs = previous.buildInputs ++ [ login_manager ];
      mesonFlags = previous.mesonFlags ++ [ "-Dsd-bus-provider=libelogind" ];
    });
    sdl3 = sdl3.override { systemdLibs = eudev; };
    ibus = (ibus.override { systemd = null; }).overrideAttrs (previous: {
      configureFlags = previous.configureFlags ++ [ "--disable-systemd-services" ];
      enableParallelInstalling = false;
    });
    samba = (samba.override { systemdLibs = null; }).overrideAttrs (previous: {
      wafConfigureFlags = previous.wafConfigureFlags ++ [ "--without-systemd" ];
    });
    mpd = (mpd.override { systemdLibs = null; }).overrideAttrs (previous: {
      mesonFlags = filter service_manager_flag_absence (
        map service_manager_feature_flag previous.mesonFlags
      );
    });
    speechd = speechd.override { withSystemd = false; };
    xwayland =
      (xwayland.override {
        systemdLibs = eudev;
        xkbcomp = keysym_compiler;
        xkeyboard_config = keymap_data;
      }).overrideAttrs
        (previous: {
          patches = (previous.patches or [ ]) ++ [ ./foreign_code/xwayland-keymap.patch ];
        });
    sdbus-cpp_2 = bus_library;
    hyprlock = hyprlock.override { systemdLibs = null; };
    hypridle = hypridle.override { systemdLibs = null; };
    weechat-unwrapped = weechat-unwrapped.overrideAttrs (previous: {
      buildInputs = filter login_library_absence previous.buildInputs;
    });
    brightnessctl =
      (brightnessctl.override { systemd = login_manager; }).overrideAttrs
        (previous: {
          postPatch = (previous.postPatch or "") + login_library_patch "Makefile";
        });
    cef-binary = cef-binary.override { systemdLibs = eudev; };
    freerdp = (freerdp.override { systemd = null; }).overrideAttrs (previous: {
      cmakeFlags = previous.cmakeFlags ++ [ "-DWITH_LIBSYSTEMD=OFF" ];
    });
    libnvme = libnvme.override { systemd = null; };
    linux = linux.override {
      structuredExtraConfig = {
        IMA_DISABLE_HTABLE = packages.lib.kernel.yes;
        CFG80211_WEXT = packages.lib.mkForce packages.lib.kernel.no;
        MEM_ALLOC_PROFILING_ENABLED_BY_DEFAULT = packages.lib.mkForce packages.lib.kernel.no;
      };
      kernelPatches = linux.kernelPatches ++ map kernel_patch kernel_patch_names;
    };
    rtkit =
      (rtkit.override { systemdLibs = login_manager; }).overrideAttrs
        (previous: {
          postPatch = (previous.postPatch or "") + login_dependency_patch;
        });
    udisks = udisks.override { systemdLibs = login_manager; };
    xdg-desktop-portal = xdg-desktop-portal.override { enableSystemd = false; };
    xdg-desktop-portal-termfilechooser =
      (xdg-desktop-portal-termfilechooser.override { systemdLibs = login_manager; })
      .overrideAttrs
        (previous: {
          mesonFlags = map bus_provider_flag previous.mesonFlags;
        });

    accountsservice =
      (accountsservice.override { systemdLibs = login_manager; }).overrideAttrs
        (previous: {
          mesonFlags = previous.mesonFlags ++ [ "-Delogind=true" ];
        });

    vlc = vlc.override { systemdLibs = eudev; };
    lxc = lxc.override { systemd = eudev; };
    crun = crun.override { systemdMinimal = eudev; };
    drbd = drbd.override { systemd = eudev; };
    podman = podman.override { systemdLibs = container_login_library; };
    libgudev = libgudev.overrideAttrs { doCheck = false; };
    gjs = gjs.overrideAttrs { doCheck = false; };
    libsecret = libsecret.overrideAttrs { doCheck = false; };
    gtkmm4 = gtkmm4.overrideAttrs { doCheck = false; };
    libcanberra = libcanberra.overrideAttrs { enableParallelInstalling = false; };
    pythonPackagesExtensions = pythonPackagesExtensions ++ [
      terminal_test_absence
      binding_engine_absence
    ];
    qt6 = fixed_scope interface_fix qt6;
    qt6Packages = fixed_scope display_manager_fix qt6Packages;
    login_pam =
      (linux-pam.override { withLogind = false; }).overrideAttrs
        (previous: {
          postPatch = hierarchy_paths previous.postPatch;
          buildInputs = previous.buildInputs ++ [ login_manager ];
          mesonFlags = map elogind_feature_flag previous.mesonFlags;
        });
    polkit =
      (polkit.override {
        useSystemd = false;
        elogind = login_manager;
      }).overrideAttrs
        (previous: {
          mesonFlags = map hierarchy_paths previous.mesonFlags;
          postPatch = hierarchy_paths previous.postPatch;
          postInstall = hierarchy_paths previous.postInstall;
        });
    elogind = login_manager;
    networkmanager = network_manager;
    libnma = network_library;
    networkmanagerapplet = networkmanagerapplet.override {
      networkmanager = network_manager;
      libnma = network_library;
    };
    dbus = dbus.override { enableSystemd = false; };
    gcr_4 = gcr_4.override { systemdSupport = false; };
    seatd = seat_manager;
    hyprland = compositor;
    xdg-desktop-portal-hyprland =
      xdg-desktop-portal-hyprland.overrideAttrs
        (previous: {
          postInstall = compositor_path previous.postInstall;
          postPatch = (previous.postPatch or "") + portal_exit_patch;
        });
    msmtp = msmtp.override { withSystemd = false; };
    mpv-unwrapped = mpv-unwrapped.overrideAttrs (previous: {
      postFixup =
        replaceStrings [ "addDriverRunpath $out/bin/mpv\n" ] [ "" ]
          previous.postFixup;
    });
    openssh = openssh.override { isNixos = false; };
    gvfs = gvfs.overrideAttrs (previous: {
      buildInputs = previous.buildInputs ++ [ login_manager ];
    });
    grub2 = grub2.overrideAttrs (previous: {
      patches = (previous.patches or [ ]) ++ [
        ./foreign_code/grub-fallback-entry-presence.patch
        ./foreign_code/grub-linear-volume-write.patch
      ];
    });
    grub2_efi = grub2_efi.overrideAttrs (previous: {
      patches = (previous.patches or [ ]) ++ [
        ./foreign_code/grub-bootnext.patch
      ];
    });
    efifs = callPackage ./efifs {
      patches = [ ./foreign_code/efifs-device-iterate.patch ];
    };
    volume_driver = callPackage ./volume_driver {
      source = callPackage ./volume_driver/source { };
    };
    yubikey-touch-detector = yubikey-touch-detector.overrideAttrs (previous: {
      patches = (previous.patches or [ ]) ++ [
        ./foreign_code/touch-detector-ssh-watcher.patch
      ];
    });
    dri-pkgconfig-stub = dri-pkgconfig-stub.override { mesa = hierarchy_drivers; };
    libva = libva.override { mesa = hierarchy_drivers; };
    libva-minimal = libva-minimal.override { mesa = hierarchy_drivers; };
    libvdpau = libvdpau.override { mesa = hierarchy_drivers; };
    libgbm = libgbm.override {
      libglvnd = libglvnd // {
        driverLink = "/usr";
      };
    };
    ffmpeg = ffmpeg.overrideAttrs driver_runpath_absence;
    ffmpeg-headless = ffmpeg-headless.overrideAttrs driver_runpath_absence;
    ocl-icd = ocl-icd.overrideAttrs (previous: {
      configureFlags = map (replaceStrings
        [
          "/run/opengl-driver/etc/OpenCL/vendors"
        ]
        [ "/etc/OpenCL/vendors" ]
      ) previous.configureFlags;
    });
    lilv = lilv.overrideAttrs (previous: {
      mesonFlags = map (replaceStrings
        [
          "/run/current-system/sw/lib/lv2"
        ]
        [ "/usr/lib/lv2" ]
      ) previous.mesonFlags;
    });
    oh-my-zsh = oh-my-zsh.overrideAttrs text_path_fixup;
    neovim-unwrapped = neovim-unwrapped.overrideAttrs text_path_fixup;
    zsh = zsh.overrideAttrs text_path_fixup;
    bluez = bluez.override { udev = eudev; };
    nfs-utils = network_file_system;
    zfs = zfs.override {
      nfs-utils = network_file_system;
      systemdMinimal = eudev;
      systemdLibs = eudev;
    };
    weston = (weston.override { seatd = seat_manager; }).overrideAttrs (previous: {
      mesonFlags = previous.mesonFlags ++ [ "-Dsystemd=false" ];
    });
    wireplumber = wireplumber.overrideAttrs (previous: {
      buildInputs = filter login_library_absence previous.buildInputs ++ [
        login_manager
      ];
      mesonFlags = map elogind_feature_flag previous.mesonFlags ++ [
        "-Dsystemd=disabled"
      ];
    });
    sudo = sudo.overrideAttrs (previous: {
      configureFlags = map hierarchy_paths previous.configureFlags;
    });
    libvirt =
      (libvirt.override {
        systemd = eudev;
        enableXen = false;
      }).overrideAttrs
        (previous: {
          preConfigure = hierarchy_paths previous.preConfigure;
          postInstall = hierarchy_paths previous.postInstall;
        });
    discord = plain_discord.overrideAttrs (previous: {
      installPhase = driver_paths previous.installPhase;
      buildInputs = previous.buildInputs ++ [ eudev ];
    });
    vendor_neutral_dispatch = libglvnd.overrideAttrs (previous: {
      env = previous.env // {
        NIX_CFLAGS_COMPILE =
          replaceStrings
            [
              "${driverLink}/share/glvnd/egl_vendor.d:"
            ]
            [ "" ]
            previous.env.NIX_CFLAGS_COMPILE;
      };
      postFixup = "";
    });
    web_engine = webkitgtk_4_1.overrideAttrs (previous: {
      patches = filter bubblewrap_patch_absence previous.patches ++ [
        store_sandbox_patch
      ];
    });
    vulkan_loader = vulkan-loader.overrideAttrs (previous: {
      cmakeFlags = map configuration_directory_flag previous.cmakeFlags;
    });
    glibc_loader = glibc.overrideAttrs (previous: {
      pname = "glibc-loader";
      patches = filter loader_cache_patch_absence previous.patches;
    });
    device_mapper_rules = runCommand "device-mapper-rules" { } (
      ''
        rule_directory="$out/lib/udev/rules.d"
        mkdir --parents "$rule_directory"
      ''
      + concatMapStrings rule_link device_mapper_rule_names
    );
  };
  unit_free_package = name: {
    inherit name;
    value = unit_absence (fixes.${name} or packages.${name});
  };
in
fixes
// listToAttrs (map unit_free_package unit_names)
// {
  kdePackages = fixed_scope agent_fix kdePackages;
}
