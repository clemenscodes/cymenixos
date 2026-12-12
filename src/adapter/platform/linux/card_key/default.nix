{ lib }:
let
  inherit (lib) concatMapStrings escapeShellArg optionalString;
  client_data_hash = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  card_line = card: "${card.relying_party} ${card.salt}\n";
in
{
  inherit client_data_hash;
  challenge_text = cards: concatMapStrings card_line cards;
  text =
    {
      challenge_file,
      firmware_image ? null,
      subject,
    }:
    let
      key_text =
        if firmware_image == null then
          ''printf '%s\n%s' "$1" "$secret"''
        else
          ''printf '%s\n%s\n%s' "$1" "$secret" "$firmware_digest"'';
    in
    optionalString (firmware_image != null) ''
      firmware_digest=""
      if firmware_image=$(sha256sum < ${escapeShellArg firmware_image}); then
        firmware_digest=''${firmware_image%% *}
      else
        printf 'The firmware %s is unreadable.\n' ${escapeShellArg firmware_image} \
          > /dev/console
      fi
    ''
    + ''
      fido_devices() {
        for card_path in /sys/class/hidraw/*; do
          descriptor="$card_path/device/report_descriptor"
          if [ -r "$descriptor" ] &&
            [ "$(od -An -tx1 -N3 "$descriptor" | tr -d ' ')" = 06d0f1 ]; then
            echo "/dev/$(basename "$card_path")"
          fi
        done
      }
      card_devices() {
        card_wait=0
        while [ "$card_wait" -lt 120 ]; do
          card_list=$(fido_devices)
          if [ -n "$card_list" ]; then
            printf '%s\n' "$card_list"
            return 0
          fi
          if [ "$card_wait" -eq 0 ]; then
            printf 'Plug a card into the machine.\n' > /dev/console
          fi
          card_wait=$((card_wait + 1))
          sleep 0.5
        done
        printf 'No card is plugged into the machine.\n' > /dev/console
        return 1
      }
      card_keys() {
        card_devices | while read -r card_device; do
          while read -r relying_party salt; do
            printf 'Touch the card for %s.\n' ${escapeShellArg subject} > /dev/console
            answer=$(printf '%s\n' ${client_data_hash} "$relying_party" "$salt" \
              | fido2-assert -G -r -h "$card_device") || continue
            printf '%s\n' "$answer" | awk 'NR % 6 == 0' | while read -r secret; do
              ${key_text} | sha256sum | cut -d " " -f 1
            done
          done < ${challenge_file}
        done
      }
    '';
}
