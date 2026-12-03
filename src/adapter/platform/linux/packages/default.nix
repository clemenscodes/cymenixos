{ packages }:
let
  inherit (builtins)
    filter
    intersectAttrs
    replaceStrings
    ;
  inherit (packages.lib) concatMapStrings;
  inherit (packages)
    addDriverRunpath
    aquamarine
    discord
    elogind
    glibc
    hyprland
    libvirt
    linux-pam
    lvm2
    networkmanager
    polkit
    runCommand
    sdbus-cpp_2
    seatd
    sudo
    systemdLibs
    weston
    wireplumber
    ;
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
  plain_discord = discord.override { useFHSEnv = false; };
  device_mapper_rule_names = [
    "10-dm.rules"
    "11-dm-lvm.rules"
    "13-dm-disk.rules"
    "95-dm-notify.rules"
  ];
  rule_link = rule_name: ''
    ln --symbolic ${lvm2.out}/lib/udev/rules.d/${rule_name} "$rule_directory"
  '';
  state_directory_patch = ''
    grep --recursive --files-with-matches --fixed-strings --null \
      /run/systemd src \
      | xargs --null sed --in-place "s|/run/systemd|/run/elogind|g"
  '';
  login_manager = elogind.overrideAttrs (previous: {
    mesonFlags = map hierarchy_paths previous.mesonFlags;
    postPatch = previous.postPatch + state_directory_patch;
  });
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
  login_library_absence = input: input != systemdLibs;
  seat_manager =
    (seatd.override { systemdSupport = false; }).overrideAttrs
      (previous: {
        buildInputs = previous.buildInputs ++ [ login_manager ];
        mesonFlags = map seat_backend_flag previous.mesonFlags;
      });
  compositor_backend = aquamarine.override { seatd = seat_manager; };
  bus_library = sdbus-cpp_2.overrideAttrs (previous: {
    propagatedBuildInputs =
      filter login_library_absence previous.propagatedBuildInputs
      ++ [ login_manager ];
    cmakeFlags = previous.cmakeFlags ++ [ "-DSDBUSCPP_SDBUS_LIB=elogind" ];
  });
  compositor_arguments = {
    withSystemd = false;
    aquamarine = compositor_backend;
    sdbus-cpp_2 = bus_library;
  };
in
{
  linux-pam =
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
  networkmanager = networkmanager.overrideAttrs (previous: {
    mesonFlags = map hierarchy_paths previous.mesonFlags;
    postPatch =
      previous.postPatch + seat_directory_patch "src/core/nm-session-monitor.c";
  });
  seatd = seat_manager;
  hyprland = hyprland.override (
    intersectAttrs hyprland.override.__functionArgs compositor_arguments
  );
  weston = weston.override { seatd = seat_manager; };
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
  libvirt = libvirt.overrideAttrs (previous: {
    preConfigure = hierarchy_paths previous.preConfigure;
    postInstall = hierarchy_paths previous.postInstall;
  });
  discord = plain_discord.overrideAttrs (previous: {
    installPhase = driver_paths previous.installPhase;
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
}
