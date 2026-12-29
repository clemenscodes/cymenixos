{
  OVMF,
  emulation,
  fetchurl,
  platform,
  qemu_kvm,
  socat,
  stdenvNoCC,
  xz,
}:
let
  memory_system = platform.memory_machine {
    processor = null;
    authorized_keys = [ ];
    terminals = [ "ttyS0" ];
    extension.virtualization.hardware.adapter = [ "qemu" ];
  };
  stick = platform.memory_stick (platform.disk_image memory_system);
  libreboot_version = "20240612";
  libreboot_archive = "libreboot-${libreboot_version}_qemu_x86_12mb.tar.xz";
  libreboot_mirror = "https://mirrors.mit.edu/libreboot/stable";
  libreboot_images = fetchurl {
    url = "${libreboot_mirror}/${libreboot_version}/roms/${libreboot_archive}";
    hash = "sha256-ZSfTZ++NFKPuiHojO4KUnZ5DC7/RmkR9c87cGtKOh2E=";
  };
  libreboot_image = "seabios_withgrub_qemu_x86_12mb_libgfxinit_txtmode_usqwerty_grubfirst.rom";
in
stdenvNoCC.mkDerivation {
  name = "memory_stick";
  dontUnpack = true;
  nativeBuildInputs = [
    qemu_kvm
    socat
    xz
  ];
  requiredSystemFeatures = [ "kvm" ];
  buildPhase = ''
    runHook preBuild
    tar --extract --file ${libreboot_images} --strip-components 2 \
      bin/qemu_x86_12mb/${libreboot_image}
    bash ${./memory_stick.sh} ${stick}/stick.raw ${emulation.payload} ${OVMF.fd}/FV/OVMF.fd \
      ${libreboot_image}
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
