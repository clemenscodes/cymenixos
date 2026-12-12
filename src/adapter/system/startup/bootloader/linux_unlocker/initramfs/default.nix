{
  binutils,
  boot_device,
  card_key,
  cards,
  environment_path,
  firmware_image,
  keyring,
  lib,
  makeInitrdNG,
  menu_path,
  pkgsStatic,
  runCommand,
  timeout,
  writeScript,
}:
let
  inherit (lib) escapeShellArg optional;
  tools = import ../tools { inherit pkgsStatic runCommand binutils; };
  verification_presence = keyring != null;
  challenge_file = "/run/unlocker.challenge";
  volume_directory = "run/cymenixos/volume";
  lvm_configuration =
    "activation { udev_sync = 0 udev_rules = 0 } "
    + "devices { obtain_device_list_from_udev = 0 }";
  script_header = "#!/bin/busybox sh\n";
  init_script = writeScript "init" (
    script_header
    + ''
      /bin/busybox mkdir -p /bin /proc /sys /dev /run /tmp /boot
      /bin/busybox --install -s /bin
      export PATH=/bin
      mount -t proc proc /proc
      mount -t sysfs sysfs /sys
      mount -t devtmpfs devtmpfs /dev 2> /dev/null || true
      exec 0< /dev/console 1> /dev/console 2>&1
      printf '%s' ${escapeShellArg (card_key.challenge_text cards)} > ${challenge_file}
    ''
    + card_key.text {
      inherit challenge_file firmware_image;
      subject = "the disk";
    }
    + ''
      luks_devices() {
        for block in /sys/class/block/*; do
          device="/dev/''${block##*/}"
          if [ -b "$device" ] && cryptsetup isLuks "$device" 2> /dev/null; then
            echo "$device"
          fi
        done
      }
      open_devices() {
        candidate="$1"
        opened=1
        index=0
        mkdir -p /tmp/handover/${volume_directory}
        for device in $(luks_devices); do
          index=$((index + 1))
          identifier=$(cryptsetup luksUUID "$device")
          volume_key="/tmp/handover/${volume_directory}/$identifier.key"
          if printf '%s' "$candidate" |
            (umask 0277; cryptsetup luksDump --dump-volume-key --batch-mode \
              --volume-key-file "$volume_key" --key-file=- "$device" > /dev/null 2>&1) &&
            cryptsetup open --volume-key-file "$volume_key" --disable-keyring \
              "$device" "unlocker$index" 2> /dev/null; then
            opened=0
          else
            rm -f "$volume_key"
          fi
        done
        return "$opened"
      }
      unlock() {
        attempt=0
        while [ "$attempt" -lt 3 ]; do
          attempt=$((attempt + 1))
          stty -echo
          printf 'Passphrase: '
          IFS= read -r phrase
          stty echo
          printf '\n'
          for candidate in $(card_keys "$phrase"); do
            if open_devices "$candidate"; then
              return 0
            fi
          done
          printf 'No key opens the disk.\n'
        done
        return 1
      }
      until unlock; do
        sleep 10
      done
      lvm vgchange --quiet --config ${escapeShellArg lvm_configuration} --activate y
      lvm vgmknodes --quiet --config ${escapeShellArg lvm_configuration}
      mount -o ro ${escapeShellArg boot_device} /boot
      verified() {
    ''
    + (
      if verification_presence then
        ''
          mkdir -p -m 0700 /tmp/gnupg
          gpg --homedir /tmp/gnupg --batch --quiet --no-default-keyring \
            --keyring /etc/unlocker/keyring.gpg --trust-model always \
            --verify "$1.sig" "$1" 2> /dev/null
        ''
      else
        ''
          [ -r "$1" ]
        ''
    )
    + ''
      }
      menu=${escapeShellArg menu_path}
      if ! verified "$menu"; then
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
        if ! verified "$kernel" || ! verified "$initramfs"; then
          printf 'The entry %s has no valid signature.\n' "$identifier"
          return 1
        fi
        cp "$initramfs" /tmp/initramfs
        size=$(wc -c < /tmp/initramfs)
        padding=$(((4 - size % 4) % 4))
        head -c "$padding" /dev/zero >> /tmp/initramfs
        (cd /tmp/handover && find . | cpio -o -H newc 2> /dev/null) >> /tmp/initramfs
        if ! kexec --load "$kernel" --initrd=/tmp/initramfs --command-line="$parameters"; then
          return 1
        fi
        rm -rf /tmp/handover
        umount /boot
        lvm vgchange --quiet --config ${escapeShellArg lvm_configuration} --activate n || true
        kexec --exec
      }
      show_menu() {
        number=0
        awk -F '\t' '$1 == "entry" { print $2 "\t" $3 }' "$menu" |
          while IFS="$(printf '\t')" read -r identifier title; do
            number=$((number + 1))
            printf '%3d  %s\n' "$number" "$title"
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
            setsid cttyhack sh
            ;;
          r)
            reboot -f
            ;;
          "")
            ;;
          *)
            chosen=$(awk -F '\t' -v number="$answer" \
              '$1 == "entry" { count++; if (count == number) { print $2; exit } }' "$menu")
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
      source = tools.cryptsetup;
      target = "/bin/cryptsetup";
    }
    {
      source = tools.kexec;
      target = "/bin/kexec";
    }
    {
      source = tools.lvm;
      target = "/bin/lvm";
    }
    {
      source = tools.fido2_assertion;
      target = "/bin/fido2-assert";
    }
  ]
  ++ optional verification_presence {
    source = tools.gpg;
    target = "/bin/gpg";
  }
  ++ optional verification_presence {
    source = keyring;
    target = "/etc/unlocker/keyring.gpg";
  };
}
