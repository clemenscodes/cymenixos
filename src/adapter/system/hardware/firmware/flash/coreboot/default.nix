{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    ;
  inherit (packages) callPackage lib writeText;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    optional
    optionalString
    ;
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
  menu_text =
    menu:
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
      menuentry "cymenixos" --unrestricted {
        set check_signatures=no
        search --no-floppy --set=root --file /boot/grub/grub.cfg
        if [ -f /boot/grub/grub.cfg.sig ]; then
          set check_signatures=enforce
          configfile /boot/grub/grub.cfg
        else
          set check_signatures=enforce
          echo "flash: the menu of the disk has no signature"
        fi
      }
      menuentry "rescue" --unrestricted {
        linux (cbfsdisk)/rescue/kernel console=ttyS0,115200 console=tty0
        initrd (cbfsdisk)/rescue/initramfs
      }
    '';
  protection_text =
    protection:
    optionalString (protection != null) (
      let
        board = callPackage ./board_image {
          inherit (protection) configuration;
          flash_lock = protection.lock;
        };
      in
      ''
        board_layout=$(cbfstool ${board} layout -w | grep "^'BIOS'")
        saved_layout=$(cbfstool "$output" layout -w | grep "^'BIOS'")
        if [ "$board_layout" != "$saved_layout" ]; then
          echo "error: flash-writer: the BIOS of the board, $board_layout," \
            "differs from the saved one, $saved_layout" >&2
          exit 1
        fi
        offset=$(echo "$board_layout" | grep --only-matching 'offset [0-9]*' | cut -d ' ' -f 2)
        size=$(echo "$board_layout" | grep --only-matching 'size [0-9]*' | cut -d ' ' -f 2)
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
    node:
    let
      initramfs = callPackage ./rescue_initramfs {
        inherit (node.rescue) authorized_keys port;
      };
      menu = writeText "grub.cfg" (menu_text node.menu);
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
  menu_error = error.mismatch.type {
    path = [ "menu" ];
    expectation = "the menu of the GRUB in the flash, with its password hash";
    finding = "no menu";
  };
in
adapter {
  port = ports.system.hardware.firmware.flash;
  name = "coreboot";
  implementation =
    { node, dependencies, ... }:
    let
      stated_payload = (dependencies.bootloader or { }).payload or null;
      text =
        if stated_payload == null then
          writer_text node
        else
          kernel_writer_text node stated_payload;
      errors =
        optional (
          (node.protection or null) != null && node.payload_name != "fallback/payload"
        ) payload_error
        ++ optional (stated_payload == null && node.menu == null) menu_error;
    in
    if errors != [ ] then
      { inherit errors; }
    else
      {
        interface.writer = callPackage ./writer { inherit text; };
      };
}
