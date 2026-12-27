{
  fetchurl,
  kmod,
  lib,
  stdenvNoCC,
  zstd,
  module_set_names,
}:
let
  inherit (lib) concatMapStrings hasPrefix;
  version = "7.3.7-3";
  release = "${version}-cachyos-eac";
  archive_directory = "https://archive.cachyos.org/archive/cachyos";
  archive =
    name: sha256:
    fetchurl {
      url = "${archive_directory}/${name}-${version}-x86_64.pkg.tar.zst";
      inherit sha256;
    };
  hashes = {
    kernel = "1hsc9p9r0xavjdm6ba6f0mff3km6nvz614n2icp6sk86ydanj08z";
    zfs = "1mf3cghjfx2xj2dqsalbv6qgxjj6ymbvsbsp35q6ix782m9p2yin";
  };
  kernel_archive = archive "linux-cachyos-eac" hashes.kernel;
  module_archives.zfs = archive "linux-cachyos-eac-zfs" hashes.zfs;
  module_archive =
    name:
    if hasPrefix "zfs" name then
      module_archives.zfs
    else
      throw "cachyos_eac: CachyOS signs no module set ${name} for its kernel of EAC";
  unpack_line =
    archive:
    "zstd --decompress --stdout ${archive} | tar --extract --directory unpacked\n";
in
stdenvNoCC.mkDerivation {
  pname = "linux-cachyos-eac";
  inherit version;
  dontUnpack = true;
  nativeBuildInputs = [
    kmod
    zstd
  ];
  buildPhase = ''
    mkdir unpacked
    ${unpack_line kernel_archive}${
      concatMapStrings (name: unpack_line (module_archive name)) module_set_names
    }
  '';
  installPhase = ''
    mkdir --parents "$out/lib"
    cp unpacked/usr/lib/modules/${release}/vmlinuz "$out/bzImage"
    cp --recursive unpacked/usr/lib/modules "$out/lib/modules"
    rm "$out/lib/modules/${release}/vmlinuz"
    depmod --basedir "$out" ${release}
  '';
  passthru = { inherit release; };
}
