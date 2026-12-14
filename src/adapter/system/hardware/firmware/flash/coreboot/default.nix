{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    match
    ;
  inherit (cymenixos)
    adapter
    error
    linux
    packages
    ports
    structure
    type
    ;
  inherit (packages) callPackage lib writeText;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    optional
    optionals
    optionalString
    ;
  inherit (structure) field list_field;
  rescue = structure "coreboot rescue" {
    authorized_keys = list_field type.text;
    port = field type.integer { default = 22; };
  };
  options = structure "coreboot options" {
    switches = field (type.map type.boolean) { default = { }; };
    values = field (type.map type.text) { default = { }; };
  };
  image = structure "coreboot graphics bios image" {
    url = field type.text { };
    hash = field type.text { };
  };
  member = structure "coreboot graphics bios member" {
    path = field type.text { };
    offset = field type.integer { };
  };
  graphics_bios = structure "coreboot graphics bios" {
    image = field image { };
    member = field member { };
    digest = field type.text { };
    identifier = field type.text { };
  };
  protection = structure "coreboot protection" {
    configuration = field type.file { };
    options = field options { default = { }; };
    graphics_bios = field (type.option graphics_bios) { default = null; };
    lock = field type.boolean { default = false; };
  };
  menu = structure "coreboot menu" {
    superuser = field type.text { default = "owner"; };
    password_hash = field type.text { };
  };
  grub = callPackage ./grub { };
  rescue_names = [
    "font.pf2"
    "font.pf2.sig"
    "grub.cfg"
    "grub.cfg.sig"
    "kernel"
    "kernel.sig"
    "initramfs"
    "initramfs.sig"
  ];
  kernel = callPackage ./rescue_kernel { };
  grub_modules = [
    "ahci"
    "argon2"
    "at_keyboard"
    "ata"
    "btrfs"
    "cbfs"
    "configfile"
    "cryptodisk"
    "echo"
    "ehci"
    "ext2"
    "fat"
    "gcry_dsa"
    "gcry_rijndael"
    "gcry_rsa"
    "gcry_sha256"
    "gcry_sha512"
    "halt"
    "linux"
    "loadenv"
    "luks"
    "luks2"
    "lvm"
    "normal"
    "ohci"
    "part_gpt"
    "part_msdos"
    "password_pbkdf2"
    "pbkdf2"
    "pgp"
    "reboot"
    "search"
    "search_fs_file"
    "serial"
    "sleep"
    "squash4"
    "terminal"
    "test"
    "uhci"
    "usbms"
    "usb_keyboard"
    "zfs"
  ];
  early_configuration = writeText "early.cfg" ''
    set check_signatures=enforce
    export check_signatures
    normal (cbfsdisk)/rescue/grub.cfg
  '';
  disk_entry = location: ''
    menuentry "cymenixos" --unrestricted {
      set check_signatures=no
      search --no-floppy --set=root --file ${location}
      if [ -f ${location}.sig ]; then
        set check_signatures=enforce
        configfile ${location}
      else
        set check_signatures=enforce
        echo "flash: the menu of the disk has no signature"
      fi
    }
  '';
  menu_text =
    menu: disk_location:
    let
      user = menu.superuser;
    in
    ''
      loadfont (cbfsdisk)/rescue/font.pf2
      set superusers=${escapeShellArg user}
      password_pbkdf2 ${user} ${menu.password_hash}
      serial --unit=0 --speed=115200
      terminal_input --append serial
      terminal_output --append serial
      set serial_terminal=present
      export serial_terminal
      set timeout=2
      set default=0
      set fallback=1
    ''
    + optionalString (disk_location != null) (disk_entry disk_location)
    + ''
      menuentry "rescue" --unrestricted {
        linux (cbfsdisk)/rescue/kernel console=ttyS0,115200 console=tty0
        initrd (cbfsdisk)/rescue/initramfs
      }
    '';
  graphics_options =
    stated_bios:
    let
      file = callPackage ./graphics_bios { graphics_bios = stated_bios; };
    in
    {
      switches.VGA_BIOS = true;
      values = {
        VGA_BIOS_FILE = "\"${file}\"";
        VGA_BIOS_ID = "\"${stated_bios.identifier}\"";
      };
    };
  option_absence = {
    switches = { };
    values = { };
  };
  protection_options =
    stated_protection: option_absence // stated_protection.options or { };
  board_options =
    stated_protection:
    let
      stated_options = protection_options stated_protection;
      bios = stated_protection.graphics_bios or null;
      bios_options = if bios == null then option_absence else graphics_options bios;
    in
    {
      switches = stated_options.switches // bios_options.switches;
      values = stated_options.values // bios_options.values;
    };
  protection_text =
    protection:
    optionalString (protection != null) (
      let
        board = callPackage ./board_image {
          inherit (protection) configuration;
          options = board_options protection;
          flash_lock = protection.lock;
        };
      in
      ''
        board_layout=$(cbfstool ${board} layout -w | grep "^'BIOS'")
        offset=$(echo "$board_layout" | grep --only-matching 'offset [0-9]*' | cut -d ' ' -f 2)
        size=$(echo "$board_layout" | grep --only-matching 'size [0-9]*' | cut -d ' ' -f 2)
        descriptor_status=0
        descriptor_text=$(ifdtool -d "$output" 2>&1) || descriptor_status=$?
        if [ "$descriptor_status" != 0 ]; then
          echo "error: flash-writer: ifdtool failed with status $descriptor_status:" \
            "$descriptor_text" >&2
          exit 1
        fi
        if ! region_line=$(grep 'Flash Region 1 (BIOS)' <<< "$descriptor_text"); then
          echo "error: flash-writer: the saved image has no descriptor with a BIOS region:" \
            "$descriptor_text" >&2
          exit 1
        fi
        region_start=$((0x$(echo "$region_line" | awk '{ print $5 }')))
        region_end=$((0x$(echo "$region_line" | awk '{ print $7 }') + 1))
        if [ "$(stat --format %s ${board})" != "$(stat --format %s "$output")" ] ||
          [ "$offset" -lt "$region_start" ] ||
          [ "$((offset + size))" != "$region_end" ]; then
          echo "error: flash-writer: the BIOS of the board, $board_layout, differs from" \
            "the BIOS region of the descriptor of the saved image, $region_line" >&2
          exit 1
        fi
        dd if=${board} of="$output" bs=4096 skip=$((offset / 4096)) seek=$((offset / 4096)) \
          count=$((size / 4096)) conv=notrunc status=none
      ''
    );
  payload_error = error.mismatch.type {
    path = [ "payload_name" ];
    expectation =
      "fallback/payload, which a protected flash starts, "
      + "since its coreboot has no SeaBIOS";
    finding = "another payload";
  };
  signature_text =
    signer: file:
    "gpg --batch --yes ${
      optionalString (signer != null) "--local-user ${escapeShellArg signer} "
    }--detach-sign --output \"${file}.sig\" \"${file}\"\n";
  writer_text =
    node: disk_location:
    let
      initramfs = callPackage ./rescue_initramfs {
        inherit (node.rescue) authorized_keys port;
      };
      menu = writeText "grub.cfg" (menu_text node.menu disk_location);
      key_flags = concatMapStringsSep " " (
        key: "--pubkey ${key}"
      ) node.signature.public_keys;
      payload = node.payload_name;
      sign = signature_text node.signature.signer;
      signatures =
        sign "$work/font.pf2"
        + sign "$work/grub.cfg"
        + sign "$work/kernel"
        + sign "$work/initramfs";
      rescue_files = rescue_names;
      file_addition = name: ''
        cbfstool "$output" add -f "$work/${name}" -n rescue/${name} -t raw
      '';
    in
    ''
      source_image="$1"
      output="$2"
      host_key="$3"
      work=$(mktemp --directory)
      work_release() {
        find "$work" -type f -exec shred --remove {} +
        rm --recursive --force "$work"
      }
      trap work_release EXIT
      install --mode 0600 "$source_image" "$output"
      ${
        protection_text (node.protection or null)
      }      mkdir --parents "$work/key/etc/dropbear"
      install --mode 0600 "$host_key" "$work/key/etc/dropbear/dropbear_ed25519_host_key"
      cp ${initramfs}/initrd "$work/initramfs"
      chmod u+w "$work/initramfs"
      truncate --size=%4 "$work/initramfs"
      (cd "$work/key" && find . -print0 | cpio --quiet --null --create --format=newc --owner=0:0) \
        >> "$work/initramfs"
      cp ${kernel}/kernel "$work/kernel"
      cp ${menu} "$work/grub.cfg"
      cp ${grub}/share/grub/euro.pf2 "$work/font.pf2"
      chmod u+w "$work/font.pf2"
      chmod u+w "$work/kernel" "$work/grub.cfg"
      ${signatures}${grub}/bin/grub-mkimage \
        --format i386-coreboot --output "$work/grub.elf" --prefix '(cbfsdisk)/rescue' \
        --config ${early_configuration} \
        ${key_flags} ${concatStringsSep " " grub_modules}
      for name in ${payload} ${
        concatStringsSep " " (map (name: "rescue/${name}") rescue_files)
      }; do
        if cbfstool "$output" print | grep --quiet "^$name "; then
          cbfstool "$output" remove -n "$name"
        fi
      done
      cbfstool "$output" add-payload -f "$work/grub.elf" -n ${payload} -c lzma
      ${concatStringsSep "" (map file_addition rescue_files)}echo "flash-writer: $output written"
    '';
  kernel_writer_text =
    node: stated_payload:
    let
      payload = node.payload_name;
    in
    ''
      source_image="$1"
      output="$2"
      install --mode 0600 "$source_image" "$output"
      ${protection_text (node.protection or null)}      for name in ${payload} ${
        concatStringsSep " " (map (name: "rescue/${name}") rescue_names)
      }; do
        if cbfstool "$output" print | grep --quiet "^$name "; then
          cbfstool "$output" remove -n "$name"
        fi
      done
      cbfstool "$output" add-payload -f ${stated_payload.kernel} \
        -I ${stated_payload.initramfs} -C ${escapeShellArg stated_payload.command_line} \
        -n ${payload}
      echo "flash-writer: $output written"
    '';
  option_name_presence = name: match "[A-Z0-9_]+" name != null;
  option_value_presence = value: match ".*\n.*" value == null;
  option_errors =
    kind: expectation: presence: kind_options:
    let
      refusal = name: !(presence name kind_options.${name});
      refused_names = filter refusal (attrNames kind_options);
      option_error =
        name:
        error.mismatch.type {
          path = [
            "protection"
            "options"
            kind
            name
          ];
          inherit expectation;
          finding = name;
        };
    in
    map option_error refused_names;
  switch_presence = name: _: option_name_presence name;
  value_presence =
    name: value: option_name_presence name && option_value_presence value;
  digest_error = error.mismatch.type {
    path = [
      "protection"
      "graphics_bios"
      "digest"
    ];
    expectation = "a SHA-256 digest of 64 hexadecimal digits in lower case";
    finding = "another text";
  };
  switch_expectation = "the name of a Kconfig option of capitals, digits and underscores";
  value_expectation = "a Kconfig option with a value of one line";
  protection_errors =
    stated_protection:
    let
      inherit (protection_options stated_protection) switches values;
      bios = stated_protection.graphics_bios or null;
      digest_presence = bios == null || match "[0-9a-f]{64}" bios.digest != null;
    in
    option_errors "switches" switch_expectation switch_presence switches
    ++ option_errors "values" value_expectation value_presence values
    ++ optional (!digest_presence) digest_error;
  emulated_password_hash = "grub.pbkdf2.sha512.10000.AA.BB";
  menu_error = error.mismatch.type {
    path = [ "menu" ];
    expectation = "the menu of the GRUB in the flash, with its password hash";
    finding = "no menu";
  };
in
adapter {
  port = ports.system.hardware.firmware.flash;
  name = "coreboot";
  kernel_interfaces = [ "linux" ];
  realizations = [ "emulation" ];
  dependencies.realizations.bootloader = type.realizations "bootloader" channels.bootloader;
  settings = structure "coreboot" {
    payload_name = field type.text { default = "fallback/payload"; };
    rescue = field rescue { default = { }; };
    menu = field (type.option menu) { default = null; };
    protection = field (type.option protection) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      flash = node // settings;
      stated_protection = flash.protection or null;
      bootloader_offers = dependencies.realizations.bootloader;
      bootloader =
        if bootloader_offers == [ ] then
          null
        else
          (builtins.head bootloader_offers).value;
      stated_payload =
        if bootloader == null then null else bootloader.payload or null;
      disk_location =
        if bootloader == null then
          null
        else
          linux.boot_menu.location bootloader.files.mount_point bootloader.menu.path;
      text =
        if stated_payload == null then
          writer_text flash disk_location
        else
          kernel_writer_text flash stated_payload;
      errors =
        optional (
          stated_protection != null && flash.payload_name != "fallback/payload"
        ) payload_error
        ++ optional (stated_payload == null && flash.menu == null) menu_error
        ++ optionals (stated_protection != null) (protection_errors stated_protection);
    in
    if errors != [ ] then
      { inherit errors; }
    else
      {
        interface.writer = callPackage ./writer { inherit text; };
        interface.realization.emulation = [
          {
            settings.adapters.coreboot = {
              protection = null;
              menu.password_hash = emulated_password_hash;
            };
          }
        ];
      };
}
