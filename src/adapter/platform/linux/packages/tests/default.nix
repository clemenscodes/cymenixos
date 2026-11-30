{ packages, ... }:
let
  inherit (builtins)
    any
    baseNameOf
    concatStringsSep
    match
    ;
  patched = import ../. { inherit packages; };
  nixos_path = text: match ".*/run/(current-system|wrappers).*" text != null;
  libvirt_pattern = ".*/run/(wrappers|booted-system|libvirt/nix-[a-z]+).*";
  libvirt_path = text: match libvirt_pattern text != null;
  flag_text = concatStringsSep " ";
  elogind_tracking_presence =
    text: match ".*-Dsession_tracking=elogind.*" text != null;
  loader_cache_patch_presence =
    patch: baseNameOf patch == "dont-use-system-ld-so-cache.patch";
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
]
