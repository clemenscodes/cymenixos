{ cymenixos, ... }:
let
  inherit (cymenixos.type) realizations;
  bootloader_channel = cymenixos.linux.structures.channels.bootloader;
  bootloader_work =
    dependencies: (builtins.head dependencies.realizations.bootloader).value;
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    error
    linux
    packages
    ports
    ;
  inherit (packages) callPackage lib;
  inherit (lib) optional;
  image_writer = cymenixos.tree.families."system/storage/disks/image_writer";
  disc_file = "disk.iso";
  boot_code_file = "boot_code.img";
  root_format = "squashfs";
  medium_name = "optical_disc";
  format_error =
    file_system:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a root file system the optical image writes, ${root_format}";
      finding = file_system.format;
    };
  identifier_absence =
    stated_root:
    error.absence.identifier {
      path = [ ];
      inherit (stated_root) pool_name;
    };
  installation_absence = error.absence.installation {
    path = [ ];
    inherit medium_name;
  };
  xorriso_options = identifier: [
    "-as mkisofs"
    "-quiet"
    "-iso-level 3"
    "-rational-rock"
    "-volid ${identifier}"
    "-eltorito-boot ${boot_code_file}"
    "-no-emul-boot"
    "-boot-load-size 4"
    "-boot-info-table"
    "-output ${disc_file}"
  ];
  format_text =
    {
      stated_root,
      bootloader,
    }:
    let
      root_file = "$medium/${stated_root.partition.identifier}";
      boot_code = bootloader.installation.optical_disc;
      options = concatStringsSep " " (xorriso_options stated_root.pool.identifier);
    in
    ''
      capacity="$2"
      mkdir --parents "$(dirname "${root_file}")"
      cp ${boot_code} "$medium/${boot_code_file}"
      fakeroot -- ${stated_root.file_system.writer} "$root" "${root_file}"
      xorriso ${options} "$medium"
      chmod --recursive u+w "$root" "$medium"
      rm --recursive "$root" "$medium"
      disc_size=$(stat --format=%s ${disc_file})
      disc_capacity=$(numfmt --from=iec "$capacity")
      if [ "$disc_size" -gt "$disc_capacity" ]; then
        echo "error: disk-writer: image of $disc_size bytes exceeds" \
          "capacity of $disc_capacity bytes" >&2
        exit 1
      fi
    '';
  writer_program = text: callPackage ./writer { inherit text; };
  optical_image =
    { dependencies, ... }:
    let
      inherit (dependencies) disks;
      bootloader = bootloader_work dependencies;
      stated_root = image_writer.root dependencies;
      inherit (stated_root) pool file_system;
      format_errors = optional (file_system.format != root_format) (
        format_error file_system
      );
      medium_errors =
        optional (pool.identifier == null) (identifier_absence stated_root)
        ++ optional (bootloader.installation.optical_disc == null) installation_absence;
      errors = image_writer.errors {
        inherit stated_root format_errors medium_errors;
        container_errors = optional (stated_root.volume != null) (
          image_writer.volume_error stated_root
        );
      };
      disk = image_writer.disk {
        inherit stated_root disks;
        file = disc_file;
        medium = medium_name;
      };
      writer = writer_program (
        ''
          medium="$PWD/medium"
        ''
        + image_writer.text {
          inherit dependencies bootloader;
          boot_root = "$medium";
          boot_location = linux.boot_menu.location bootloader.files.mount_point;
          format_text = format_text { inherit stated_root bootloader; };
        }
      );
    in
    {
      inherit errors;
      interface = {
        inherit writer;
        disks = [ disk ];
      };
    };
in
adapter {
  port = ports.system.storage.disks;
  name = "optical_image";
  dependencies.realizations.bootloader = realizations "bootloader" bootloader_channel;
  kernel_interfaces = [ "linux" ];
  implementation = optical_image;
}
