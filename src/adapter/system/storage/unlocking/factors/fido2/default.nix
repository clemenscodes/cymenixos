{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    mapAttrs
    match
    ;
  inherit (cymenixos)
    adapter
    cost
    error
    packages
    ports
    structure
    type
    ;
  inherit (packages) lib libfido2;
  inherit (lib) genAttrs;
  salt_pattern = "[A-Za-z0-9+/]{43}=";
  fingerprint_pattern = "[0-9a-f]{16}";
  recipient_pattern = "age1[02-9ac-hj-np-z]{58}";
  sealing_salt = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=";
  client_data_hash = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  early_programs = packages.callPackage ./early_programs {
    inherit (cymenixos.linux) early_program;
  };
  card_modules = [
    "usbhid"
    "hid_generic"
    "xhci_pci"
    "ehci_pci"
  ];
  assertion_text = ''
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
    first_half() {
      printf '%s' "$1" | base64 -d | head -c 32 | base64 | tr -d '\n'
    }
    second_half() {
      printf '%s' "$1" | base64 -d | tail -c 32 | base64 | tr -d '\n'
    }
    card_secrets() {
      card_devices | while read -r card_device; do
        while read -r relying_party salt sealing_salt _; do
          printf 'Touch the card for %s.\n' "$2" > /dev/console
          salts=$({
            printf '%s' "$salt" | base64 -d
            printf '%s' "$sealing_salt" | base64 -d
          } | base64 | tr -d '\n')
          if answer=$(printf '%s\n' ${client_data_hash} "$relying_party" "$salts" |
            fido2-assert -G -r -h "$card_device"); then
            printf '%s\n' "$answer" | awk 'NR % 6 == 0' | while read -r card_secret; do
              printf '%s %s\n' "$(first_half "$card_secret")" \
                "$(second_half "$card_secret")"
            done
          fi
        done < "$1"
      done
    }
  '';
  card = structure "fido2 card" {
    fingerprint = structure.field type.text { cost = cost.activation; };
    recipient = structure.field (type.option type.text) {
      default = null;
      cost = cost.activation;
    };
  };
  fingerprint_error =
    name: fingerprint:
    error.mismatch.type {
      path = [
        "cards"
        name
        "fingerprint"
      ];
      expectation = "16 hexadecimal digits in lowercase";
      finding = fingerprint;
    };
  recipient_error =
    name: recipient:
    error.mismatch.type {
      path = [
        "cards"
        name
        "recipient"
      ];
      expectation = "a recipient of age of X25519";
      finding = recipient;
    };
  salt_error =
    salt:
    error.mismatch.type {
      path = [ "salt" ];
      expectation = "32 bytes in base64";
      finding = salt;
    };
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "fido2";
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  settings = structure "fido2" {
    relying_party = structure.field type.text {
      default = "cymenixos";
      cost = cost.installation;
    };
    salt = structure.field type.text { cost = cost.installation; };
    cards = structure.field (type.map card) {
      default = { };
      cost = cost.activation;
    };
  };
  implementation =
    { settings, ... }:
    let
      fingerprint = name: settings.cards.${name}.fingerprint;
      fingerprint_conformity =
        name: match fingerprint_pattern (fingerprint name) != null;
      deviant_names = filter (name: !(fingerprint_conformity name)) (
        attrNames settings.cards
      );
      salt_errors =
        if match salt_pattern settings.salt == null then
          [ (salt_error settings.salt) ]
        else
          [ ];
      fingerprint_errors = map (
        name: fingerprint_error name (fingerprint name)
      ) deviant_names;
      recipient = name: settings.cards.${name}.recipient;
      recipient_names = filter (name: recipient name != null) (
        attrNames settings.cards
      );
      recipient_conformity = name: match recipient_pattern (recipient name) != null;
      deviant_recipient_names = filter (
        name: !(recipient_conformity name)
      ) recipient_names;
      recipient_errors = map (
        name: recipient_error name (recipient name)
      ) deviant_recipient_names;
      recipients = genAttrs recipient_names recipient;
    in
    {
      errors = salt_errors ++ fingerprint_errors ++ recipient_errors;
      interface = {
        realization.root = [ { command.programs = [ libfido2 ]; } ];
        key = {
          origin = "card";
          path = null;
          inherit (settings) relying_party salt;
          card_fingerprints = mapAttrs (_: card: card.fingerprint) settings.cards;
          sealing = {
            salt = sealing_salt;
            inherit recipients;
          };
          modules = card_modules;
        };
        assertion = {
          challenge = "${settings.relying_party} ${settings.salt} ${sealing_salt}\n";
          text = assertion_text;
          contents = [ "${lib.getBin libfido2}/bin/fido2-assert" ];
          programs = [ early_programs.assertion ];
        };
        kernel.options = [ "HIDRAW" ];
      };
    };
}
