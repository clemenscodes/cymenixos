{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    error
    linux
    packages
    ports
    ;
  inherit (packages) callPackage lib pkgsStatic;
  inherit (lib) escapeShellArg optional;
  image_writer = linux.image_writer { inherit cymenixos; };
  archive_file = "memory.tar";
  root_format = "squashfs";
  medium_name = "memory_archive";
  format_error =
    file_system:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a root file system the memory image writes, ${root_format}";
      finding = file_system.format;
    };
  table_error =
    table:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a root in a pool of the memory";
      finding = "a pool of the table ${table}";
    };
  format_text =
    {
      stated_root,
      hierarchy,
      flavor,
    }:
    let
      root_file = "$archive${stated_root.pool.identifier}/${stated_root.partition.identifier}";
      parameters = escapeShellArg (concatStringsSep " " hierarchy.parameters);
    in
    ''
      capacity="$2"
      mkdir --parents "$(dirname "${root_file}")" image
      fakeroot -- ${stated_root.file_system.writer} "$root" "${root_file}"
      chmod --recursive u+w "$root" "$medium"
      rm --recursive "$root" "$medium"
      (cd "$archive" && find . -print0 | cpio --quiet --null --create --format=newc --owner=0:0) \
        > root.cpio
      rm --recursive "$archive"
      cp ${hierarchy.kernel} image/kernel
      cp ${hierarchy.initramfs} image/initrd
      chmod u+w image/initrd
      truncate --size=%4 image/initrd
      cat root.cpio >> image/initrd
      rm root.cpio
      printf '%s init=%s/flavors/%s/activation\n' ${parameters} "$generation" ${flavor} \
        > image/parameters
      cp ${pkgsStatic.kexec-tools}/bin/kexec image/kexec
      tar --create --file ${archive_file} --directory image .
      chmod --recursive u+w image
      rm --recursive image
      archive_size=$(stat --format=%s ${archive_file})
      archive_capacity=$(numfmt --from=iec "$capacity")
      if [ "$archive_size" -gt "$archive_capacity" ]; then
        echo "error: disk-writer: image of $archive_size bytes exceeds" \
          "capacity of $archive_capacity bytes" >&2
        exit 1
      fi
    '';
  writer_program = text: callPackage ./writer { inherit text; };
  memory_image =
    { dependencies, ... }:
    let
      inherit (dependencies)
        bootloader
        disks
        flavors
        hierarchies
        ;
      stated_root = image_writer.root dependencies;
      inherit (stated_root) pool file_system;
      flavor = flavors.settings.default_flavor;
      format_errors =
        optional (file_system.format != root_format) (format_error file_system)
        ++ optional (pool.table != "memory") (table_error pool.table);
      errors = image_writer.errors {
        inherit stated_root format_errors;
        medium_errors = [ ];
        container_errors = optional (stated_root.volume != null) (
          image_writer.volume_error stated_root
        );
      };
      disk = image_writer.disk {
        inherit stated_root disks;
        file = archive_file;
        medium = medium_name;
      };
      writer = writer_program (
        ''
          medium="$PWD/medium"
          archive="$PWD/archive"
        ''
        + image_writer.text {
          inherit dependencies;
          boot_root = "$medium";
          boot_location = linux.boot_menu.location bootloader.files.mount_point;
          format_text = format_text {
            inherit stated_root flavor;
            hierarchy = hierarchies.${flavor};
          };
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
  name = "memory_image";
  implementation = memory_image;
}
