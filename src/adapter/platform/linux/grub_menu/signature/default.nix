{
  packages,
  process,
}:
{
  settings,
  boot_directory,
  menu_directory,
  efi_signer ? null,
  efi_certificates ? [ ],
  efi_system_directory ? null,
  efi_driver_directory ? null,
  predecessors ? [ "activation" ],
}:
let
  inherit (packages)
    coreutils
    findutils
    gnused
    gnugrep
    gnupg
    lib
    opensc
    openssl
    osslsigncode
    p11-kit
    pkcs11-provider
    pinentry-curses
    pinentry-gnome3
    sbsigntool
    util-linux
    writeText
    writeShellApplication
    yubico-piv-tool
    ;
  inherit (builtins) filter head replaceStrings;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    escapeShellArgs
    hasPrefix
    optionals
    optionalString
    removePrefix
    splitString
    ;
  inherit (process) program_step;
  home = "/run/cymenixos/signature";
  forwarded_socket_name = "S.gpg-agent.remote";
  signer_flag = optionalString (
    settings != null && settings.signer != null
  ) "--local-user ${escapeShellArg settings.signer} ";
  key_imports = concatMapStringsSep "\n" (
    key: "gpg --batch --quiet --import ${escapeShellArg key}"
  ) (if settings == null then [ ] else settings.public_keys);
  provider_template = writeText "openssl-pkcs11.cnf" ''
    openssl_conf = openssl_init
    [openssl_init]
    providers = provider_section
    [provider_section]
    default = default_section
    pkcs11 = pkcs11_section
    [default_section]
    activate = 1
    [pkcs11_section]
    module = ${pkcs11-provider}/lib/ossl-modules/pkcs11.so
    pkcs11-module-path = @module@
    pkcs11-module-token-pin = file:@pin@
    pkcs11-module-cache-pins = cache
    activate = 1
  '';
  local_module = "${yubico-piv-tool}/lib/libykcs11.so";
  remote_module = "${p11-kit}/lib/pkcs11/p11-kit-client.so";
  card_presence =
    module:
    "pkcs11-tool --module ${module} --list-token-slots | grep --quiet YubiKey";
  card_signer_presence = efi_signer != null && efi_signer.engine == "pkcs11";
  signer_key = escapeShellArg efi_signer.key;
  signer_certificate = escapeShellArg efi_signer.certificate;
  key_attributes = splitString ";" (removePrefix "pkcs11:" efi_signer.key);
  identifier_attributes = filter (hasPrefix "id=") key_attributes;
  card_key_identifier = replaceStrings [ "%" ] [ "" ] (
    removePrefix "id=" (head identifier_attributes)
  );
  engine_flag = optionalString (
    efi_signer != null && efi_signer.engine != null
  ) "--engine ${escapeShellArg efi_signer.engine} ";
  loader_text = optionalString (efi_system_directory != null) ''
    loader="$root${efi_system_directory}/EFI/BOOT/BOOTX64.EFI"
    if [ -f "$loader" ]; then
      printf '%s\0' "$loader"
    fi
  '';
  driver_text = optionalString (efi_driver_directory != null) ''
    driver_directory="$root${efi_driver_directory}"
    if [ -d "$driver_directory" ]; then
      find "$driver_directory" -type f -name '*.efi' -print0
    fi
  '';
  boot_file_text = ''
    find "$root${boot_directory}" -type f ! -name '*.sig' -print0
    ${loader_text}${driver_text}'';
  argument_text = ''
    printf '%s\0' "$@"
  '';
  pending_text = source_text: ''
    efi_directory=${home}/efi
    rm --recursive --force "$efi_directory"
    install --directory --mode 0700 "$efi_directory"
    trap 'rm --recursive --force "$efi_directory"' EXIT
    efi_pending="$efi_directory/pending"
    : > "$efi_pending"
    {
      ${source_text}
    } |
      while IFS= read -r -d "" file; do
        if [ "$(head --bytes 2 "$file")" != MZ ]; then
          continue
        fi
        verified=0
        for certificate in ${
          escapeShellArgs ([ efi_signer.certificate ] ++ efi_certificates)
        }; do
          if sbverify --cert "$certificate" "$file" > /dev/null; then
            verified=1
          fi
        done
        if [ "$verified" -eq 0 ]; then
          printf '%s\0' "$file" >> "$efi_pending"
        fi
      done
  '';
  card_race_text = ''
    stop_tree() {
      local tree_pid="$1"
      local child_text=""
      local child_pids=()
      local child_pid
      if [ ! -d "/proc/$tree_pid" ]; then
        return 0
      fi
      kill -STOP "$tree_pid"
      if [ -r "/proc/$tree_pid/task/$tree_pid/children" ]; then
        child_text=$(cat "/proc/$tree_pid/task/$tree_pid/children")
      fi
      read -r -a child_pids <<< "$child_text"
      for child_pid in "''${child_pids[@]}"; do
        stop_tree "$child_pid"
      done
      if [ -d "/proc/$tree_pid" ]; then
        kill -KILL "$tree_pid"
      fi
    }
    card_worker() {
      card_machine="$1"
      card_module="$2"
      agent_socket="$3"
      if [ -n "$4" ]; then
        export P11_KIT_SERVER_ADDRESS="$4"
      fi
      worker_directory="$efi_directory/card.$card_machine"
      install --directory --mode 0700 "$worker_directory"
      pin_reply=$(setpriv --reuid="''${SUDO_UID-0}" --regid="''${SUDO_GID-0}" --clear-groups \
        gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
        "GET_PASSPHRASE --data X X PIN PIN+of+the+card+in+$card_machine+for+the+boot+of+$HOSTNAME" \
        /bye < /dev/null)
      pin_line=$(grep --max-count 1 '^D ' <<< "$pin_reply") || return 1
      encoded_pin="''${pin_line:2}"
      printf -v pin_text '%b' "''${encoded_pin//%/\\x}"
      (umask 0077 && printf '%s\n' "$pin_text" > "$worker_directory/pin")
      pin_text=""
      sed --expression "s|@module@|$card_module|" \
        --expression "s|@pin@|$worker_directory/pin|" ${provider_template} \
        > "$worker_directory/openssl.cnf"
      pkcs11-tool --module "$card_module" --read-object --type cert \
        --id ${card_key_identifier} --output-file "$worker_directory/certificate.der"
      openssl x509 -inform DER -in "$worker_directory/certificate.der" \
        -out "$worker_directory/certificate.pem"
      export OPENSSL_CONF="$worker_directory/openssl.cnf"
      while IFS= read -r -d "" file; do
        target="$worker_directory/signed$file"
        mkdir --parents "$(dirname "$target")"
        osslsigncode sign -key ${signer_key} -certs "$worker_directory/certificate.pem" \
          -in "$file" -out "$target" > /dev/null
      done < "$efi_pending"
    }
    if [ -s "$efi_pending" ]; then
      runtime_directory="/run/user/''${SUDO_UID-0}"
      worker_pids=()
      worker_machines=()
      if ${card_presence local_module}; then
        local_agent="''${CARD_AGENT_SOCKET:-$runtime_directory/gnupg/S.gpg-agent}"
        card_worker "$HOSTNAME" ${local_module} "$local_agent" "" &
        worker_pids+=("$!")
        worker_machines+=("$HOSTNAME")
      fi
      for card_socket in "$runtime_directory"/p11-kit-remote/*/pkcs11; do
        card_address="unix:path=$card_socket"
        if [ ! -S "$card_socket" ] ||
          ! P11_KIT_SERVER_ADDRESS="$card_address" ${card_presence remote_module}; then
          continue
        fi
        machine_directory="''${card_socket%/pkcs11}"
        card_machine="''${machine_directory##*/}"
        agent_socket="$runtime_directory/gnupg-remote/$card_machine/S.gpg-agent"
        card_worker "$card_machine" ${remote_module} "$agent_socket" "$card_address" &
        worker_pids+=("$!")
        worker_machines+=("$card_machine")
      done
      if [ "''${#worker_pids[@]}" -eq 0 ]; then
        echo "boot-signature: no card is reachable through PKCS#11, plugged in or forwarded" >&2
        exit 1
      fi
      echo "boot-signature: the cards in ''${worker_machines[*]} race to sign" >&2
      card_winner=""
      while [ -z "$card_winner" ]; do
        if [ "''${#worker_pids[@]}" -eq 0 ]; then
          echo "boot-signature: no card signed the programs of EFI" >&2
          exit 1
        fi
        finished_pid=""
        finished_status=0
        wait -n -p finished_pid "''${worker_pids[@]}" || finished_status=$?
        remaining_pids=()
        remaining_machines=()
        for position in "''${!worker_pids[@]}"; do
          if [ "''${worker_pids[$position]}" = "$finished_pid" ]; then
            if [ "$finished_status" -eq 0 ]; then
              card_winner="''${worker_machines[$position]}"
            fi
          else
            remaining_pids+=("''${worker_pids[$position]}")
            remaining_machines+=("''${worker_machines[$position]}")
          fi
        done
        worker_pids=("''${remaining_pids[@]}")
        worker_machines=("''${remaining_machines[@]}")
      done
      for worker_pid in "''${worker_pids[@]}"; do
        disown "$worker_pid"
        stop_tree "$worker_pid"
      done
      while IFS= read -r -d "" file; do
        cp "$efi_directory/card.$card_winner/signed$file" "$file.signed"
        chmod --reference="$file" "$file.signed"
        mv "$file.signed" "$file"
      done < "$efi_pending"
      echo "boot-signature: the card in $card_winner signed the programs of EFI" >&2
    fi
    rm --recursive --force "$efi_directory"
  '';
  file_signing_text = ''
    while IFS= read -r -d "" file; do
      sbsign ${engine_flag}--key ${signer_key} --cert ${signer_certificate} \
        --output "$file.signed" "$file"
      chmod --reference="$file" "$file.signed"
      mv "$file.signed" "$file"
    done < "$efi_pending"
    rm --recursive --force "$efi_directory"
  '';
  signing_text =
    if card_signer_presence then card_race_text else file_signing_text;
  efi_text = optionalString (efi_signer != null) (
    pending_text boot_file_text + signing_text
  );
  menu_text = optionalString (settings != null) ''
    home=${home}
    local_home="$home/local"
    staging="$home/staging"
    pending="$home/pending"
    local_presence=""
    local_pid=""
    remote_names=()
    remote_links=()
    worker_pids=()
    worker_names=()
    stop_worker() {
      local worker_pid="$1"
      local child_text=""
      local child_pids=()
      local child_pid
      if [ -z "$worker_pid" ] || [ ! -d "/proc/$worker_pid" ]; then
        return 0
      fi
      kill -STOP "$worker_pid"
      if [ -r "/proc/$worker_pid/task/$worker_pid/children" ]; then
        child_text=$(cat "/proc/$worker_pid/task/$worker_pid/children")
      fi
      read -r -a child_pids <<< "$child_text"
      for child_pid in "''${child_pids[@]}"; do
        stop_worker "$child_pid"
      done
      if [ -d "/proc/$worker_pid" ]; then
        kill -KILL "$worker_pid"
      fi
    }
    release() {
      stop_worker "$local_pid"
      for worker_pid in "''${worker_pids[@]}"; do
        stop_worker "$worker_pid"
      done
      if [ -n "''${GPG_TTY-}" ]; then
        stty echo < "$GPG_TTY"
      fi
      if [ -d "$local_home" ]; then
        GNUPGHOME="$local_home" gpgconf --kill all
      fi
      for remote_link in "''${remote_links[@]}"; do
        rm --force "$remote_link"
      done
      rm --recursive --force "$home"
    }
    trap release EXIT
    rm --recursive --force "$home"
    mkdir --parents "$local_home" "$staging/local"
    chmod 0700 "$home" "$local_home"
    if tty_path=$(tty); then
      export GPG_TTY="$tty_path"
    fi
    : > "$pending"
    for directory in "$root${boot_directory}" "$root${menu_directory}"; do
      if [ ! -d "$directory" ]; then
        continue
      fi
      find "$directory" -type f -name '*.sig' -print0 |
        while IFS= read -r -d "" signature; do
          if [ ! -e "''${signature%.sig}" ]; then
            rm "$signature"
          fi
        done
      find "$directory" -type f ! -name '*.sig' ! -name grubenv -print0 |
        while IFS= read -r -d "" file; do
          if [ ! -e "$file.sig" ] || [ "$file" -nt "$file.sig" ]; then
            printf '%s\0' "$file" >> "$pending"
          fi
        done
    done
    if [ ! -s "$pending" ]; then
      exit 0
    fi
    import_keys() {
      :
      ${key_imports}
    }
    printf 'pinentry-program %s\nallow-loopback-pinentry\n' \
      ${pinentry-curses}/bin/pinentry-curses > "$local_home/gpg-agent.conf"
    printf 'disable-ccid\npcsc-shared\n' > "$local_home/scdaemon.conf"
    if GNUPGHOME="$local_home" gpg --batch --card-status > "$local_home/card"; then
      local_presence=yes
      GNUPGHOME="$local_home" import_keys
    else
      GNUPGHOME="$local_home" gpgconf --kill all
    fi
    runtime_directory="/run/user/''${SUDO_UID-0}"
    for socket_candidate in "$runtime_directory/gnupg/${forwarded_socket_name}" \
      "$runtime_directory"/gnupg-remote/*/S.gpg-agent; do
      if [ ! -S "$socket_candidate" ] ||
        ! gpg-connect-agent --no-autostart --raw-socket "$socket_candidate" \
          /bye > /dev/null; then
        continue
      fi
      if [ "$socket_candidate" = "$runtime_directory/gnupg/${forwarded_socket_name}" ]; then
        remote_name=forwarded
      else
        machine_directory="''${socket_candidate%/S.gpg-agent}"
        remote_name="''${machine_directory##*/}"
      fi
      remote_home="$home/remote.$remote_name"
      mkdir --parents "$remote_home" "$staging/$remote_name"
      chmod 0700 "$remote_home"
      remote_link=$(GNUPGHOME="$remote_home" gpgconf --list-dirs agent-socket)
      mkdir --parents "$(dirname "$remote_link")"
      ln --symbolic --force "$socket_candidate" "$remote_link"
      remote_links+=("$remote_link")
      GNUPGHOME="$remote_home" import_keys
      remote_names+=("$remote_name")
    done
    if [ -z "$local_presence" ] && [ "''${#remote_names[@]}" -eq 0 ]; then
      echo "error: boot-signature: no card here and no forwarded agent" >&2
      exit 1
    fi
    sign_pending() {
      worker_name="$1"
      worker_home="$2"
      card_pin="$3"
      autostart_flags=()
      if [ "$worker_name" != local ]; then
        autostart_flags=(--no-autostart)
      fi
      while IFS= read -r -d "" file; do
        target="$staging/$worker_name$file.sig"
        mkdir --parents "$(dirname "$target")"
        if [ -n "$card_pin" ]; then
          GNUPGHOME="$worker_home" gpg --batch --yes "''${autostart_flags[@]}" \
            --pinentry-mode loopback --passphrase-fd 3 ${signer_flag}--detach-sign \
            --output "$target" "$file" 3<<< "$card_pin" < /dev/null
        else
          GNUPGHOME="$worker_home" gpg --batch --yes "''${autostart_flags[@]}" \
            ${signer_flag}--detach-sign --output "$target" "$file" < /dev/null
        fi
      done < "$pending"
    }
    decode_pin() {
      decoded_pin=""
      while IFS= read -r reply_line; do
        if [ "''${reply_line:0:2}" = "D " ]; then
          printf -v decoded_pin '%b' "''${reply_line:2}"
        fi
      done <<< "''${1//%/\\x}"
    }
    session_pin() {
      decoded_pin=""
      person_identifier="''${SUDO_UID-}"
      person_group="''${SUDO_GID-}"
      if [ -z "$person_identifier" ] || [ -z "$person_group" ]; then
        return 0
      fi
      runtime_directory="/run/user/$person_identifier"
      display_name=""
      for display_socket in "$runtime_directory"/wayland-*; do
        if [ -S "$display_socket" ]; then
          display_name="''${display_socket##*/}"
          break
        fi
      done
      if [ -z "$display_name" ]; then
        return 0
      fi
      pin_reply=$(printf '%s\n' "SETTITLE CymenixOS" \
        "SETDESC PIN of the card here for the boot files" "SETPROMPT PIN" GETPIN BYE |
        setpriv --reuid="$person_identifier" --regid="$person_group" --clear-groups \
          env XDG_RUNTIME_DIR="$runtime_directory" WAYLAND_DISPLAY="$display_name" \
          DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime_directory/bus" \
          ${pinentry-gnome3}/bin/pinentry-gnome3)
      decode_pin "$pin_reply"
    }
    sign_here() {
      session_pin
      card_pin="$decoded_pin"
      if [ -z "$card_pin" ] && [ -n "''${GPG_TTY-}" ]; then
        printf 'PIN of the card here for the boot files: ' > "$GPG_TTY"
        stty -echo < "$GPG_TTY"
        IFS= read -r card_pin < "$GPG_TTY"
        stty echo < "$GPG_TTY"
        printf '\n' > "$GPG_TTY"
      fi
      sign_pending local "$local_home" "$card_pin"
    }
    sign_there() {
      remote_name="$1"
      remote_home="$home/remote.$remote_name"
      pin_reply=$(env -u GPG_TTY -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
        GNUPGHOME="$remote_home" gpg-connect-agent --no-autostart \
        "GET_PASSPHRASE --data X X PIN Boot+files+of+$HOSTNAME" /bye < /dev/null)
      decode_pin "$pin_reply"
      card_pin="$decoded_pin"
      if [ -z "$card_pin" ]; then
        echo "error: boot-signature: the agent of $remote_name gave no PIN" >&2
        return 1
      fi
      sign_pending "$remote_name" "$remote_home" "$card_pin"
    }
    if [ -n "$local_presence" ]; then
      sign_here &
      local_pid=$!
      worker_pids+=("$local_pid")
      worker_names+=(local)
    fi
    for remote_name in "''${remote_names[@]}"; do
      sign_there "$remote_name" &
      worker_pids+=("$!")
      worker_names+=("$remote_name")
    done
    echo "boot-signature: the agents of ''${worker_names[*]} race to sign" >&2
    winner=""
    while [ -z "$winner" ]; do
      if [ "''${#worker_pids[@]}" -eq 0 ]; then
        echo "error: boot-signature: no card signed" >&2
        exit 1
      fi
      finished=""
      finished_status=0
      wait -n -p finished "''${worker_pids[@]}" || finished_status=$?
      remaining_pids=()
      remaining_names=()
      for position in "''${!worker_pids[@]}"; do
        if [ "''${worker_pids[$position]}" = "$finished" ]; then
          if [ "$finished_status" -eq 0 ]; then
            winner="''${worker_names[$position]}"
          fi
        else
          remaining_pids+=("''${worker_pids[$position]}")
          remaining_names+=("''${worker_names[$position]}")
        fi
      done
      worker_pids=("''${remaining_pids[@]}")
      worker_names=("''${remaining_names[@]}")
    done
    for worker_pid in "''${worker_pids[@]}"; do
      disown "$worker_pid"
      stop_worker "$worker_pid"
    done
    worker_pids=()
    while IFS= read -r -d "" file; do
      cp "$staging/$winner$file.sig" "$file.sig"
    done < "$pending"
    echo "boot-signature: signed by the card $winner" >&2
  '';
  runtime_inputs = [
    coreutils
    findutils
    gnused
    gnugrep
    gnupg
    opensc
    openssl
    osslsigncode
    sbsigntool
    util-linux
  ];
  file_signature_program = writeShellApplication {
    name = "efi-signature";
    runtimeInputs = runtime_inputs;
    text = pending_text argument_text + signing_text;
  };
  signature_program = writeShellApplication {
    name = "boot-signature";
    runtimeInputs = runtime_inputs;
    text = ''
      root="$1"
      ${efi_text}${menu_text}'';
  };
in
{
  program = signature_program;
  file_program =
    if efi_signer == null then
      null
    else
      "${file_signature_program}/bin/efi-signature";
  steps = optionals (settings != null || efi_signer != null) [
    (program_step "boot_signature" "${signature_program}/bin/boot-signature" [
      ""
    ] predecessors)
  ];
}
