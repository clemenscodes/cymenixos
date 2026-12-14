{
  closureInfo,
  lib,
  stdenvNoCC,
}:
let
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    getExe
    optionalString
    ;
  image_closure_room = {
    copies = 2;
    addition = 1073741824;
  };
  gibibyte_format = "BEGIN { printf \"%.1f GiB\", bytes / 1073741824 }";
  writing =
    {
      machine,
      disk_size,
      store_placement,
      disk_passphrase,
      root_preparation,
      closure_roots,
      closure_room,
      report_tag,
    }:
    let
      disks =
        machine.outcome.interfaces."system.storage.disks"
          or (throw "an image of the disks needs a machine that states system.storage.disks");
      disk_writer = getExe disks.writer;
      store_closure = closureInfo {
        rootPaths = [ machine.generation ] ++ closure_roots;
      };
      store_path_files = {
        image = "''";
        closure = "${store_closure}/store-paths";
      };
      closure_copies = toString closure_room.copies;
      closure_addition = toString closure_room.addition;
      closure_disk_size = ''
        closure_bytes=$(cat ${store_closure}/total-nar-size)
        room_bytes=$((closure_bytes * ${closure_copies} + ${closure_addition}))
        disk_size=$(((room_bytes + 1048575) / 1048576 * 1048576))
        disk_size_text=$(awk -v bytes="$disk_size" '${gibibyte_format}')
      '';
      stated_size = if disk_size == null then "1G" else disk_size;
      stated_disk_size = ''
        disk_size=${stated_size}
        disk_size_text=${stated_size}
      '';
      disk_report = ''echo "${report_tag}: writing disk ($disk_size_text)"'';
      disk_size_commands =
        if disk_size == null && store_placement == "closure" then
          closure_disk_size
        else
          stated_disk_size;
      passphrase_file = if disk_passphrase == null then "''" else "passphrase.txt";
      passphrase_commands = optionalString (disk_passphrase != null) ''
        printf '%s' ${escapeShellArg disk_passphrase} > passphrase.txt
      '';
      preparation_argument =
        if root_preparation == null then "" else " ${root_preparation}";
    in
    {
      inherit store_closure;
      write_commands = ''
        ${passphrase_commands}${disk_size_commands}${disk_report}
        ${disk_writer} ${machine.generation} "$disk_size" \
          ${
            store_path_files.${store_placement}
          } ${passphrase_file}${preparation_argument}
      '';
    };
  image =
    machine:
    let
      image_writing = writing {
        inherit machine;
        disk_size = null;
        store_placement = "closure";
        disk_passphrase = null;
        root_preparation = null;
        closure_roots = [ ];
        closure_room = image_closure_room;
        report_tag = "disk_image";
      };
      disks =
        machine.outcome.interfaces."system.storage.disks"
          or (throw "an image of the disks needs a machine that states system.storage.disks");
      disk_names = concatMapStringsSep " " (disk: disk.file) disks.disks;
    in
    stdenvNoCC.mkDerivation {
      name = "disk-image";
      dontUnpack = true;
      buildPhase = image_writing.write_commands;
      installPhase = ''
        mkdir "$out"
        mv ${disk_names} "$out/"
        printf '%s\n' ${machine.generation} > "$out/generation"
      '';
    };
in
{
  inherit writing image image_closure_room;
}
