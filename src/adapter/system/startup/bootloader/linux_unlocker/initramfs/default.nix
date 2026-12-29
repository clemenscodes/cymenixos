{
  environment_path,
  lib,
  makeInitrdNG,
  menu_path,
  opening_text,
  layers,
  programs,
  public_keys,
  timeout,
  tools,
  verification_text,
  writeScript,
}:
let
  inherit (builtins) genList length;
  inherit (lib)
    concatStrings
    escapeShellArg
    imap0
    reverseList
    unique
    ;
  key_directory = "/etc/unlocker/keys";
  layer_count = length layers;
  layer_functions =
    index: layer:
    ''
      open_layer_${toString index}() {
      ${layer.opening}}
    ''
    + (
      if (layer.closing or null) == null then
        ''
          close_layer_${toString index}() {
            :
          }
        ''
      else
        ''
          close_layer_${toString index}() {
          ${layer.closing}}
        ''
    );
  layer_indices = genList (index: index) layer_count;
  opening_calls = concatStrings (
    map (index: "open_layer_${toString index} /boot\n") layer_indices
  );
  closing_calls = concatStrings (
    map (index: "  close_layer_${toString index} /boot\n") (
      reverseList layer_indices
    )
  );
  verification_definition =
    if verification_text == null then
      ''
        boot_file_verified() {
          [ -r "$1" ]
        }
      ''
    else
      verification_text
      + ''
        boot_file_verified() {
          verified "$1" ${key_directory}
        }
      '';
  script_header = "#!/bin/busybox sh\n";
  init_script = writeScript "init" (
    script_header
    + ''
      /bin/busybox mkdir -p /bin /proc /sys /dev /run /tmp /boot
      /bin/busybox --install -s /bin
      export PATH=/bin
      mount -t proc proc /proc
      mount -t sysfs sysfs /sys
      if ! mountpoint -q /dev; then
        mount -t devtmpfs devtmpfs /dev
      fi
      exec 0< /dev/console 1> /dev/console 2>&1
    ''
    + opening_text
    + ''
      until open_locations /tmp/handover; do
        sleep 10
      done
    ''
    + concatStrings (imap0 layer_functions layers)
    + opening_calls
    + verification_definition
    + ''
      menu=${escapeShellArg menu_path}
      if ! boot_file_verified "$menu"; then
        printf 'The menu %s has no valid signature.\n' "$menu"
        menu=/dev/null
      fi
      next=""
      if [ -r ${escapeShellArg environment_path} ]; then
        next=$(sed -n 's/^next_entry=//p' ${escapeShellArg environment_path} | head -n 1)
        next=''${next##*>}
      fi
      entry_field() {
        awk -F '\t' -v identifier="$1" -v field="$2" \
          '$1 == "entry" && $2 == identifier { print $field; exit }' "$menu"
      }
      start_entry() {
        identifier="$1"
        kernel=$(entry_field "$identifier" 4)
        initramfs=$(entry_field "$identifier" 5)
        parameters=$(entry_field "$identifier" 6)
        if [ -z "$kernel" ]; then
          return 1
        fi
        if ! boot_file_verified "$kernel" || ! boot_file_verified "$initramfs"; then
          printf 'The entry %s has no valid signature.\n' "$identifier"
          return 1
        fi
        cp "$initramfs" /tmp/initramfs
        size=$(wc -c < /tmp/initramfs)
        padding=$(((4 - size % 4) % 4))
        head -c "$padding" /dev/zero >> /tmp/initramfs
        if ! (cd /tmp/handover && find . | cpio -o -H newc) >> /tmp/initramfs; then
          printf 'error: linux-unlocker: no archive of the opened locations for %s\n' "$identifier"
          return 1
        fi
        if ! kexec --load "$kernel" --initrd=/tmp/initramfs --command-line="$parameters"; then
          return 1
        fi
        rm -rf /tmp/handover /tmp/initramfs
    ''
    + closing_calls
    + ''
        kexec --exec
      }
      show_menu() {
        position=0
        awk -F '\t' '$1 == "entry" { print $2 "\t" $3 }' "$menu" |
          while IFS="$(printf '\t')" read -r identifier title; do
            position=$((position + 1))
            printf '%3d  %s\n' "$position" "$title"
          done
        printf '  s  shell\n  r  restart\n'
      }
      chosen=""
      if [ -n "$next" ] && [ -n "$(entry_field "$next" 2)" ]; then
        chosen="$next"
        mount -o remount,rw /boot
        {
          printf 'next_entry=\n'
          head -c $((1024 - 12)) /dev/zero | tr '\0' '#'
        } > ${escapeShellArg environment_path}
        sync
        mount -o remount,ro /boot
      else
        show_menu
        printf 'Entry: '
        if read -r -t ${toString timeout} answer; then
          case "$answer" in
          s)
            PS1='rescue # ' setsid cttyhack sh
            ;;
          r)
            reboot -f
            ;;
          "")
            ;;
          *)
            chosen=$(awk -F '\t' -v position="$answer" \
              '$1 == "entry" { count++; if (count == position) { print $2; exit } }' "$menu")
            ;;
          esac
        fi
        printf '\n'
      fi
      for identifier in $chosen $(awk -F '\t' '$1 == "entry" { print $2 }' "$menu"); do
        start_entry "$identifier"
      done
      printf 'No entry starts, the machine restarts in 30 seconds.\n'
      sleep 30
      reboot -f
    ''
  );
  program_content = program: {
    source = program;
    target = "/bin/${baseNameOf program}";
  };
  key_content = index: public_key: {
    source = public_key;
    target = "${key_directory}/key-${toString index}";
  };
in
makeInitrdNG {
  name = "unlocker-initramfs";
  compressor = "xz";
  compressorArgs = [
    "--check=crc32"
    "--lzma2=dict=1MiB,preset=9e"
  ];
  contents = [
    {
      source = init_script;
      target = "/init";
    }
    {
      source = tools.busybox;
      target = "/bin/busybox";
    }
    {
      source = tools.kexec;
      target = "/bin/kexec";
    }
  ]
  ++ map program_content (unique programs)
  ++ imap0 key_content public_keys;
}
