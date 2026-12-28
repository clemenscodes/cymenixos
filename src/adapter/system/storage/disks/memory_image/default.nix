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
  inherit (packages) callPackage lib pkgsStatic;
  inherit (lib) escapeShellArg optional;
  image_writer = cymenixos.tree.families."system/storage/disks/image_writer";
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
  medium_error =
    medium:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a root in a pool of the medium ${medium_name}";
      finding = "a pool of the medium ${medium}";
    };
  format_text =
    {
      stated_root,
      kernel,
      initramfs_image,
      flavor,
    }:
    let
      root_file = "$archive${stated_root.pool.identifier}/${stated_root.partition.identifier}";
      parameters = escapeShellArg (concatStringsSep " " kernel.parameters);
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
      cp ${kernel.image} image/kernel
      cp ${initramfs_image} image/initrd
      chmod u+w image/initrd
      truncate --size=%4 image/initrd
      cat root.cpio >> image/initrd
      rm root.cpio
      printf '%s init=%s/flavors/%s/activation\n' ${parameters} "$generation_location" ${flavor} \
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
        disks
        flavors
        kernels
        initramfs
        ;
      bootloader = bootloader_work dependencies;
      stated_root = image_writer.root dependencies;
      inherit (stated_root) pool file_system;
      flavor = flavors.settings.default_flavor;
      format_errors =
        optional (file_system.format != root_format) (format_error file_system)
        ++ optional (pool.medium != medium_name) (medium_error pool.medium);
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
          inherit dependencies bootloader;
          store_copy = false;
          boot_root = "$medium";
          boot_location = linux.boot_menu.location bootloader.files.mount_point;
          format_text = format_text {
            inherit stated_root flavor;
            kernel = kernels.${flavor};
            initramfs_image = initramfs.${flavor}.image;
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
  dependencies.realizations.bootloader = realizations "bootloader" bootloader_channel;
  kernel_interfaces = [ "linux" ];
  implementation = memory_image;
}
