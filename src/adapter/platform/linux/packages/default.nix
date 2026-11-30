{ packages }:
let
  inherit (builtins) filter replaceStrings;
  inherit (packages)
    addDriverRunpath
    discord
    elogind
    glibc
    libvirt
    linux-pam
    networkmanager
    polkit
    sudo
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
in
{
  linux-pam = linux-pam.overrideAttrs (previous: {
    postPatch = hierarchy_paths previous.postPatch;
  });
  polkit = (polkit.override { useSystemd = false; }).overrideAttrs (previous: {
    mesonFlags = map hierarchy_paths previous.mesonFlags;
    postPatch = hierarchy_paths previous.postPatch;
    postInstall = hierarchy_paths previous.postInstall;
  });
  elogind = elogind.overrideAttrs (previous: {
    mesonFlags = map hierarchy_paths previous.mesonFlags;
  });
  networkmanager = networkmanager.overrideAttrs (previous: {
    mesonFlags = map hierarchy_paths previous.mesonFlags;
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
}
