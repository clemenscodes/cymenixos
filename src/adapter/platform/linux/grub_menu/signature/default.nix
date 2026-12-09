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
  predecessors ? [ "activation" ],
}:
let
  inherit (packages)
    coreutils
    findutils
    card_pinentry
    gnugrep
    gnupg
    lib
    libp11
    opensc
    p11-kit
    pinentry-curses
    pinentry-gnome3
    sbsigntool
    util-linux
    writeText
    writeShellApplication
    yubico-piv-tool
    ;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    escapeShellArgs
    optionals
    optionalString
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
  engine_configuration =
    module:
    writeText "openssl-pkcs11.cnf" ''
      openssl_conf = openssl_init
      [openssl_init]
      engines = engine_section
      [engine_section]
      pkcs11 = pkcs11_section
      [pkcs11_section]
      engine_id = pkcs11
      dynamic_path = ${libp11}/lib/engines/pkcs11.so
      MODULE_PATH = ${module}
      init = 0
    '';
  local_module = "${yubico-piv-tool}/lib/libykcs11.so";
  remote_module = "${p11-kit}/lib/pkcs11/p11-kit-client.so";
  card_presence =
    module:
    "pkcs11-tool --module ${module} --list-token-slots | grep --quiet YubiKey";
  card_selection_text =
    optionalString (efi_signer != null && efi_signer.engine == "pkcs11")
      ''
        card_directory=/run/cymenixos/signature/card
        release_card() {
          rm --recursive --force "$card_directory"
        }
        trap release_card EXIT
        rm --recursive --force "$card_directory"
        install --directory --mode 0700 "$card_directory"
        card_pin() {
          pin_reply=$(printf '%s\n' "SETDESC PIN of the card for the boot of $HOSTNAME" GETPIN BYE |
            card-pinentry)
          pin_line=$(grep --max-count 1 '^D ' <<< "$pin_reply") || {
            echo "boot-signature: no agent gave the PIN of the card" >&2
            return 1
          }
          encoded_pin="''${pin_line:2}"
          printf -v pin_text '%b' "''${encoded_pin//%/\\x}"
        }
        use_card() {
          module_configuration="$1"
          card_pin
          { cat "$module_configuration"; printf 'PIN = %s\n' "$pin_text"; } \
            > "$card_directory/openssl.cnf"
          pin_text=""
          export OPENSSL_CONF="$card_directory/openssl.cnf"
          card_selection=1
        }
        select_card() {
          if [ "$card_selection" -eq 1 ]; then
            return 0
          fi
          if ${card_presence local_module}; then
            use_card ${engine_configuration local_module}
            return 0
          fi
          for card_socket in /run/user/*/p11-kit-remote/*/pkcs11; do
            if [ -S "$card_socket" ] &&
              P11_KIT_SERVER_ADDRESS="unix:path=$card_socket" ${card_presence remote_module}; then
              export P11_KIT_SERVER_ADDRESS="unix:path=$card_socket"
              use_card ${engine_configuration remote_module}
              return 0
            fi
          done
          echo "boot-signature: no card is reachable through PKCS#11, plugged in or forwarded" >&2
          return 1
        }
        card_selection=0
      '';
  card_call = optionalString (
    efi_signer != null && efi_signer.engine == "pkcs11"
  ) "select_card\n        ";
  engine_flag = optionalString (
    efi_signer != null && efi_signer.engine != null
  ) "--engine ${escapeShellArg efi_signer.engine} ";
  loader_text = optionalString (efi_system_directory != null) ''
    loader="$root${efi_system_directory}/EFI/BOOT/BOOTX64.EFI"
    if [ -f "$loader" ]; then
      printf '%s\0' "$loader"
    fi
  '';
  efi_text =
    optionalString (efi_signer != null) card_selection_text
    + optionalString (efi_signer != null) ''
      {
        find "$root${boot_directory}" -type f ! -name '*.sig' -print0
        ${loader_text}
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
          if [ "$verified" -eq 1 ]; then
            continue
          fi
          ${card_call}sbsign ${engine_flag}--key ${escapeShellArg efi_signer.key} \
            --cert ${escapeShellArg efi_signer.certificate} --output "$file.signed" "$file"
          chmod --reference="$file" "$file.signed"
          mv "$file.signed" "$file"
        done
    '';
  menu_text = optionalString (settings != null) ''
    home=${home}
    local_home="$home/local"
    remote_home="$home/remote"
    staging="$home/staging"
    pending="$home/pending"
    forwarded_socket=""
    remote_agent_socket=""
    local_presence=""
    local_pid=""
    remote_pid=""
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
      stop_worker "$remote_pid"
      if [ -n "''${GPG_TTY-}" ]; then
        stty echo < "$GPG_TTY"
      fi
      if [ -d "$local_home" ]; then
        GNUPGHOME="$local_home" gpgconf --kill all
      fi
      if [ -n "$remote_agent_socket" ]; then
        rm --force "$remote_agent_socket"
      fi
      rm --recursive --force "$home"
    }
    trap release EXIT
    rm --recursive --force "$home"
    mkdir --parents "$local_home" "$remote_home" "$staging/local" "$staging/remote"
    chmod 0700 "$home" "$local_home" "$remote_home"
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
      find "$directory" -type f ! -name '*.sig' -print0 |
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
    socket_candidate="/run/user/''${SUDO_UID-0}/gnupg/${forwarded_socket_name}"
    if [ -S "$socket_candidate" ]; then
      if gpg-connect-agent --no-autostart --raw-socket "$socket_candidate" \
        /bye > /dev/null; then
        forwarded_socket="$socket_candidate"
        remote_agent_socket=$(GNUPGHOME="$remote_home" gpgconf --list-dirs agent-socket)
        mkdir --parents "$(dirname "$remote_agent_socket")"
        ln --symbolic --force "$forwarded_socket" "$remote_agent_socket"
        GNUPGHOME="$remote_home" import_keys
      fi
    fi
    if [ -z "$local_presence" ] && [ -z "$forwarded_socket" ]; then
      echo "error: boot-signature: no card here and no forwarded agent" >&2
      exit 1
    fi
    sign_pending() {
      worker_name="$1"
      worker_home="$2"
      card_pin="$3"
      autostart_flags=()
      if [ "$worker_name" = remote ]; then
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
      pin_reply=$(env -u GPG_TTY -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
        GNUPGHOME="$remote_home" gpg-connect-agent --no-autostart \
        "GET_PASSPHRASE --data X X PIN Boot+files+of+the+other+machine" /bye < /dev/null)
      decode_pin "$pin_reply"
      card_pin="$decoded_pin"
      if [ -z "$card_pin" ]; then
        echo "error: boot-signature: the forwarded agent gave no PIN" >&2
        return 1
      fi
      sign_pending remote "$remote_home" "$card_pin"
    }
    if [ -n "$local_presence" ]; then
      sign_here &
      local_pid=$!
    fi
    if [ -n "$forwarded_socket" ]; then
      echo "boot-signature: signing through $forwarded_socket" >&2
      sign_there &
      remote_pid=$!
    fi
    winner=""
    while [ -z "$winner" ]; do
      workers=()
      if [ -n "$local_pid" ]; then
        workers+=("$local_pid")
      fi
      if [ -n "$remote_pid" ]; then
        workers+=("$remote_pid")
      fi
      if [ "''${#workers[@]}" -eq 0 ]; then
        echo "error: boot-signature: no card signed" >&2
        exit 1
      fi
      finished=""
      if wait -n -p finished "''${workers[@]}"; then
        if [ "$finished" = "$local_pid" ]; then
          winner=local
        else
          winner=remote
        fi
      elif [ "$finished" = "$local_pid" ]; then
        local_pid=""
      else
        remote_pid=""
      fi
    done
    while IFS= read -r -d "" file; do
      cp "$staging/$winner$file.sig" "$file.sig"
    done < "$pending"
    echo "boot-signature: signed by the card $winner" >&2
  '';
  signature_program = writeShellApplication {
    name = "boot-signature";
    runtimeInputs = [
      coreutils
      findutils
      card_pinentry
      gnugrep
      gnupg
      opensc
      sbsigntool
      util-linux
    ];
    text = ''
      root="$1"
      ${efi_text}${menu_text}'';
  };
in
{
  program = signature_program;
  steps = optionals (settings != null || efi_signer != null) [
    (program_step "boot_signature" "${signature_program}/bin/boot-signature" [
      ""
    ] predecessors)
  ];
}
