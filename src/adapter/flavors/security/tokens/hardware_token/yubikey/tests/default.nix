{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    baseNameOf
    head
    length
    match
    parseDrvName
    readFile
    split
    ;
  inherit (cymenixos) filling type;
  inherit (cymenixos.packages.lib) hasInfix;
  file_text = readFile ../file_signature.sh;
  reader_line = "printf 'disable-ccid\\npcsc-shared\\nreader-port %s\\n' \"$reader_index\"";
  image_text = readFile ../image_signature.sh;
  cancellation_line = "echo \"error: yubikey: the agent of $remote_name gave no PIN\"";
  marked_window =
    "\"OPTION putenv=PINENTRY_USER_DATA=cymenixos-card-race\" "
    + "\\\\[[:space:]]+\"GET_CONFIRMATION";
  yubikey =
    cymenixos.tree.nodes."flavors/security/tokens/hardware_token".adapters.yubikey;
  served =
    dependencies: notifications:
    yubikey.implementation {
      node = { };
      settings = { inherit notifications; };
      inherit dependencies;
    };
  received_value =
    records:
    yubikey.implementation {
      node = { };
      settings.notifications = null;
      dependencies = silence // {
        realizations.tokens = map (
          record: record // { path = [ "provider" ]; }
        ) records;
      };
    };
  token_record = user: programs: prompts: {
    entry_names = {
      flavor = "desktop";
    }
    // (if user == null then { } else { inherit user; });
    value = {
      arrival.programs = programs;
      passphrase.prompts = prompts;
    };
  };
  learning_records = [
    (token_record "alice"
      [ "/nix/store/learning/bin/learning" ]
      [ "/nix/store/prompt/bin/prompt" ]
    )
    (token_record null [ "/nix/store/shared/bin/shared" ] [ ])
  ];
  learning_yield = received_value learning_records;
  arrival_services =
    stated_yield: (value_in stated_yield "account_services").services.login;

  silence = {
    realizations.tokens = [ ];
    realizations.notifications = [ ];
  };
  service.sender = "/bin/notify-send";
  notification_offer = provider: {
    path = [ provider ];
    entry_names.user = "alice";
    value = service;
  };
  center = silence // {
    realizations.notifications = [ (notification_offer "swaync") ];
  };
  panel_center = silence // {
    realizations.notifications = [ (notification_offer "quickshell") ];
  };
  declared = served silence;
  value_in = yielded: channel: head yielded.interface.realization.${channel};
  yielded = declared null;
  value_for = value_in yielded;
  devices = value_for "devices";
  root_work = value_for "root";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  detector_in =
    stated_yield:
    head (value_in stated_yield "account_services").services.graphical_session;
  detector = detector_in yielded;
  stated_detector = detector_in (declared true);
  center_detector = detector_in (served center null);
  panel_detector = detector_in (served panel_center null);
  silent_detector = detector_in (served center false);
in
[
  {
    name = "a yubikey offers libykcs11 of yubico-piv-tool as its module of pkcs11";
    outcome = baseNameOf yielded.interface.pkcs11_module;
    expectation = "libykcs11.so";
  }
  {
    name = "a yubikey offers its own program of decryption for the files of age";
    outcome =
      match ".*/bin/yubikey_decryption" yielded.interface.decryption_program != null;
    expectation = true;
  }
  {
    name = "a yubikey offers its own programs that sign the images of EFI and the boot files";
    outcome = {
      image = baseNameOf yielded.interface.signature.image_program;
      file = baseNameOf yielded.interface.signature.file_program;
    };
    expectation = {
      image = "yubikey_image_signature";
      file = "yubikey_file_signature";
    };
  }
  {
    name =
      "the boot files are signed through every agent the account forwarded and the card here,"
      + " side by side, and the first wins";
    outcome = {
      socket = hasInfix "$runtime_directory/gnupg/S.gpg-agent.remote" file_text;
      machines = hasInfix "\"$runtime_directory\"/gnupg-remote/*/S.gpg-agent" file_text;
      autostart = hasInfix "--no-autostart" file_text;
      prompt = hasInfix "\"$GRAPHICAL_PINENTRY\"" file_text;
      account = hasInfix "setpriv --reuid=\"$account_identifier\"" file_text;
      remote = hasInfix "sign_pending \"$remote_name\" \"$remote_home\" \"$card_pin\"" file_text;
      reader = hasInfix "disable-ccid\\npcsc-shared" file_text;
      race =
        match (
          ".*sign_pending \"[$][{]reader_home##[*]/[}]\".*&.*sign_there \"[$]remote_name\" &.*"
          + "wait -n -p finished.*"
        ) file_text != null;
    };
    expectation = {
      socket = true;
      machines = true;
      autostart = true;
      prompt = true;
      account = true;
      remote = true;
      reader = true;
      race = true;
    };
  }
  {
    name =
      "the card here takes its PIN from the agent of the account, the forwarded one in a"
      + " deployment, and never from a terminal";
    outcome =
      let
        agent_line =
          "printf '%s' \"\${CARD_AGENT_SOCKET:-"
          + "$runtime_directory/gnupg/S.gpg-agent}\"";
      in
      {
        agent = hasInfix agent_line file_text;
        request = hasInfix "--raw-socket \"$agent_socket\"" file_text;
        terminal = hasInfix "GPG_TTY" file_text || hasInfix "stty" file_text;
        without_pin = hasInfix "gave no PIN for the cards here" file_text;
      };
    expectation = {
      agent = true;
      request = true;
      terminal = false;
      without_pin = true;
    };
  }
  {
    name =
      "the images of EFI are signed by the card here and every forwarded card, side by side,"
      + " each with the PIN from the agent of the machine of its card";
    outcome = {
      local_presence = hasInfix "card_presence \"$CARD_MODULE\"" image_text;
      forwarded_presence = hasInfix "\"$runtime_directory\"/p11-kit-remote/*/pkcs11" image_text;
      pin = hasInfix "GET_PASSPHRASE" image_text;
      provider = hasInfix "osslsigncode sign -key \"$token_key\"" image_text;
      race = match ".*card_worker .*&.*wait -n -p finished_pid.*" image_text != null;
    };
    expectation = {
      local_presence = true;
      forwarded_presence = true;
      pin = true;
      provider = true;
      race = true;
    };
  }
  {
    name =
      "the images of EFI release the card from the scdaemon of every agent before they look"
      + " for it, the agent of the account here and every forwarded one";
    outcome =
      let
        forwarded_pattern =
          ".*card_release \"[$]agent_socket\".*"
          + "card_presence \"[$]CARD_CLIENT_MODULE\".*";
      in
      {
        request = hasInfix "--raw-socket \"$1\" \"SCD KILLSCD\" /bye" image_text;
        here = hasInfix "card_release \"$runtime_directory/gnupg/S.gpg-agent\"" image_text;
        forwarded = match forwarded_pattern image_text != null;
      };
    expectation = {
      request = true;
      here = true;
      forwarded = true;
    };
  }
  {
    name =
      "the boot files release the card from the scdaemon of the agent of the account before a"
      + " keyring of a reader looks for it";
    outcome =
      match ".*\"SCD KILLSCD\" /bye.*for [(][(]reader_index = 0.*" file_text != null;
    expectation = true;
  }
  {
    name =
      "every card of a reader that several cards share signs in turn, addressed by its own token"
      + " for its certificate and its key, never by the first slot";
    outcome = {
      tokens = hasInfix "card_tokens \"$worker_module\"" image_text;
      certificate = hasInfix "--token-label \"$token_label\" --read-object --type cert" image_text;
      key = hasInfix "token_key=\"$signer_key;serial=$token_serial\"" image_text;
      signing = hasInfix "osslsigncode sign -key \"$token_key\"" image_text;
      turn =
        match ".*while read -r token_serial token_label.*token_signature .*done.*" image_text
        != null;
    };
    expectation = {
      tokens = true;
      certificate = true;
      key = true;
      signing = true;
      turn = true;
    };
  }
  {
    name = "a yubikey depends optionally on the smart card of its flavor";
    outcome = {
      inherit (yubikey.dependencies.smart_card) variant;
      inherit (yubikey.dependencies.smart_card.element.port) key;
    };
    expectation = {
      variant = "option";
      key = "flavors.(flavor).security.tokens.smart_card";
    };
  }
  {
    name = "a yubikey shows no notification of a touch where no user has notifications";
    outcome = detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "";
  }
  {
    name = "a yubikey shows a notification of a touch where a user has a center of notifications";
    outcome = center_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "1";
  }
  {
    name = "a yubikey shows a notification of a touch where a panel serves the notifications";
    outcome = panel_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "1";
  }
  {
    name = "a stated absence of notifications retains a center of a user away from the detector";
    outcome = silent_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "";
  }
  {
    name = "a stated presence of notifications reaches the touch detector";
    outcome = stated_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "1";
  }
  {
    name =
      "a yubikey reads the notification services of its users from their channel, "
      + "which orders nothing, and depends on no panel and no center";
    outcome = {
      dependencies = attrNames yubikey.dependencies;
      inherit (yubikey.dependencies.realizations.notifications) variant channel;
    };
    expectation = {
      dependencies = [
        "realizations"
        "smart_card"
      ];
      variant = "realizations";
      channel = "notifications";
    };
  }
  {
    name = "a yubikey follows the notifications of its users unless it states them";
    outcome = filling {
      type = yubikey.settings;
      value = { };
    };
    expectation.notifications = null;
  }
  {
    name = "a yubikey states the presence or the absence of its notifications";
    outcome =
      map
        (
          notifications:
          type.errors {
            type = yubikey.settings;
            value = { inherit notifications; };
          }
        )
        [
          true
          false
        ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a yubikey refuses notifications beside presence and absence";
    outcome = map (settings_error: settings_error.variant) (
      type.errors {
        type = yubikey.settings;
        value.notifications = "desktop";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a yubikey offers its realization in the channels devices, account_services and root";
    outcome = attrNames yielded.interface.realization;
    expectation = [
      "account_services"
      "devices"
      "root"
    ];
  }
  {
    name =
      "a yubikey hands the devices the rules of yubikey-personalization and of the token readers"
      + " ";
    outcome = map package_name devices.rules.derivations;
    expectation = [
      "yubikey-personalization"
      "token-reader-udev-rules"
    ];
  }
  {
    name = "a yubikey hands the devices the rules of libfido2 for every FIDO2 key";
    outcome = map baseNameOf devices.rules.files;
    expectation = [ "70-u2f.rules" ];
  }
  {
    name = "a yubikey offers the root the group plugdev that the rules of FIDO2 grant";
    outcome = root_work.groups;
    expectation = [ "plugdev" ];
  }
  {
    name = "the touch detector of a yubikey is a service of the graphical session";
    outcome = detector.name;
    expectation = "yubikey_touch_detector";
  }
  {
    name = "the touch detector never uses the switch of libnotify, which it deprecates";
    outcome = detector.invocation.environment ? YUBIKEY_TOUCH_DETECTOR_LIBNOTIFY;
    expectation = false;
  }
  {
    name =
      "the touch detector never takes the socket of the agent of SSH, since a restart of that"
      + " agent would leave its proxy accepting no connection";
    outcome = detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOSSH;
    expectation = "1";
  }
  {
    name = "a yubikey hands the command its module of PKCS#11 and that of a forwarded card";
    outcome = map (variable: variable.name) root_work.command.variables;
    expectation = [
      "PKCS11_MODULE"
      "PKCS11_CLIENT_MODULE"
    ];
  }
  {
    name = "a yubikey hands the command age, its plugin and the tools of FIDO2";
    outcome = map package_name root_work.command.programs;
    expectation = [
      "age"
      "age-plugin-yubikey"
      "libfido2"
    ];
  }
  {
    name = "a yubikey offers the root the tools of the keys and leaves gnupg to the key agent";
    outcome = map package_name root_work.programs;
    expectation = [
      "python3.14-yubikey-manager"
      "yubikey-personalization"
      "yubikey-touch-detector"
      "yubioath-flutter"
      "yubico-piv-tool"
      "age-plugin-yubikey"
    ];
  }
  {
    name = "a yubikey without arrival programs starts no service of the arrival";
    outcome = arrival_services yielded;
    expectation = [ ];
  }
  {
    name = "a yubikey runs the arrival programs it receives as the service token_arrival";
    outcome = map (service: service.name) (arrival_services learning_yield);
    expectation = [ "token_arrival" ];
  }
  {
    name = "the decryption of a yubikey asks through the prompt it receives";
    outcome =
      learning_yield.interface.decryption_program
      != yielded.interface.decryption_program;
    expectation = true;
  }
  {
    name =
      "a package manager, its directories, a player, a mail client, the panel, a yubikey "
      + "and age assemble without a cycle, since the yubikey reads notifications by channel";
    outcome =
      let
        chain_desktop = fixture.desktop_flavor {
          adapter = "hyprland";
          panel.adapter = [ "quickshell" ];
        };
        chain_machine = fixture.machine {
          flavor = chain_desktop // {
            package_store.adapter = "nix";
            security = chain_desktop.security // {
              tokens.hardware_token.adapter = [ "yubikey" ];
              secrets = {
                adapter = [ "age" ];
                adapters.age.decryption.hardware_tokens = true;
              };
            };
          };
          applications = {
            package_manager.adapter = [ "nix" ];
            media.player.adapter = [ "mpv" ];
            mail.clients.adapter = [ "neomutt" ];
          };
        };
        cycle_presence = stated_error: stated_error.variant == "cycle";
      in
      builtins.filter cycle_presence chain_machine.errors;
    expectation = [ ];
  }
  {
    name =
      "every reader here has a keyring of its own whose scdaemon reaches its card alone, so"
      + " cards with the same key race under one PIN and the card touched first signs";
    outcome = {
      reader = hasInfix reader_line file_text;
      program = hasInfix "scdaemon-program %s" file_text;
      switch = hasInfix "SCD SWITCHCARD" file_text;
    };
    expectation = {
      reader = true;
      program = true;
      switch = false;
    };
  }
  {
    name =
      "the first card here checks the PIN without a touch before any card signs, a wrong PIN"
      + " is asked again with its error, and no second card ever receives a PIN the first"
      + " refused";
    outcome = {
      check = hasInfix "\"SCD CHECKPIN $2\"" file_text;
      loopback = hasInfix "\"/definq PASSPHRASE card_pin\"" file_text;
      again = hasInfix "if [[ \"$check_reply\" != *\"Bad PIN\"* ]]; then" file_text;
      error = hasInfix "error_requests=(\"SETERROR $1\")" file_text;
      remote = hasInfix "pin_error=$(plus_text \"$wrong_pin_text\")" file_text;
    };
    expectation = {
      check = true;
      loopback = true;
      again = true;
      error = true;
      remote = true;
    };
  }
  {
    name =
      "a window for the PIN that closes after its time ran out asks again with that error,"
      + " here, in every other machine and for the boot files, while a cancelled window ends"
      + " the request";
    outcome = {
      here = hasInfix "      pin_error=\"$timeout_text\"\n      continue" file_text;
      remote = hasInfix "    pin_error=$(plus_text \"$timeout_text\")\n      continue" file_text;
      image = hasInfix "    if [[ \"$pin_reply\" != *\"ERR 83886142\"* ]]; then" image_text;
      cancellation = hasInfix cancellation_line file_text;
    };
    expectation = {
      here = true;
      remote = true;
      image = true;
      cancellation = true;
    };
  }
  {
    name =
      "every machine that signs shows a window that asks for one touch of one blinking card"
      + " while its cards sign, with the mark of the race, so no other machine shows it as well,"
      + " and closes it once a card signed";
    outcome = {
      text = hasInfix "%0A%0A}Touch a blinking card to $purpose_text." file_text;
      here = hasInfix "\"SETDESC $touch_text\" MESSAGE BYE" file_text;
      windows = length (split marked_window file_text) / 2;
      closing = hasInfix "close_windows\n      return 0" file_text;
    };
    expectation = {
      text = true;
      here = true;
      windows = 2;
      closing = true;
    };
  }
]
