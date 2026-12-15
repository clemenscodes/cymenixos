{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    concatMap
    filter
    head
    readFile
    ;
  inherit (cymenixos.packages)
    age
    age-plugin-yubikey
    callPackage
    fetchurl
    lib
    linkFarm
    coreutils
    findutils
    gawk
    gnugrep
    gnupg
    gnused
    libfido2
    opensc
    openssl
    osslsigncode
    p11-kit
    pinentry-gnome3
    pinentry-tty
    pkcs11-provider
    util-linux
    writeShellApplication
    writeText
    yubico-piv-tool
    yubikey-manager
    yubikey-personalization
    yubikey-touch-detector
    yubioath-flutter
    ;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (lib)
    getExe
    optional
    unique
    ;
  inherit (ports.flavors.security.tokens) smart_card;
  command = cymenixos.linux.command_assembly { };
  console_pinentry = writeShellApplication {
    name = "console-pinentry";
    text = ''
      exec ${pinentry-tty}/bin/pinentry-tty --ttyname /dev/console "$@"
    '';
  };
  card_client_module = "${p11-kit}/lib/pkcs11/p11-kit-client.so";
  decryption_program =
    standalone_server: passphrase_prompt:
    writeShellApplication {
      name = "yubikey_decryption";
      runtimeInputs = [
        coreutils
        command
      ];
      runtimeEnv = {
        CARD_MODULE = card_module;
        CARD_CLIENT_MODULE = card_client_module;
        CONSOLE_PINENTRY = "${console_pinentry}/bin/console-pinentry";
        PINENTRY_PROGRAM = passphrase_prompt;
        CARD_SERVER = if standalone_server == null then "" else standalone_server;
      };
      text = readFile ./decryption.sh;
    };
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
  image_signature_program = writeShellApplication {
    name = "yubikey_image_signature";
    runtimeInputs = [
      coreutils
      gawk
      gnugrep
      gnupg
      gnused
      opensc
      openssl
      osslsigncode
      util-linux
    ];
    runtimeEnv = {
      CARD_MODULE = card_module;
      CARD_CLIENT_MODULE = card_client_module;
      PROVIDER_TEMPLATE = provider_template;
    };
    text = readFile ./image_signature.sh;
  };
  single_reader_gnupg = gnupg.overrideAttrs (attributes: {
    patches = (attributes.patches or [ ]) ++ [
      ./foreign_code/scdaemon-single-reader.patch
    ];
  });
  file_signature_program = writeShellApplication {
    name = "yubikey_file_signature";
    runtimeInputs = [
      coreutils
      findutils
      gnupg
      util-linux
    ];
    runtimeEnv = {
      GRAPHICAL_PINENTRY = "${pinentry-gnome3}/bin/pinentry-gnome3";
      SCDAEMON_PROGRAM = "${single_reader_gnupg}/libexec/scdaemon";
    };
    text = readFile ./file_signature.sh;
  };
  debian_revision = "01898735a015541e3ffb43c7245ac1e612f40836";
  debian_project = "https://salsa.debian.org/debian/gnupg2";
  debian_repository = "${debian_project}/-/raw/${debian_revision}";
  reader_rules = linkFarm "token-reader-udev-rules" [
    {
      name = "lib/udev/rules.d/60-scdaemon.rules";
      path = fetchurl {
        url = "${debian_repository}/debian/scdaemon.udev";
        sha256 = "08v0vp6950bz7galvc92zdss89y9vcwbinmbfcdldy8x72w6rqr3";
      };
    }
  ];
  card_module = "${yubico-piv-tool}/lib/libykcs11.so";
  detector_program = "${yubikey-touch-detector}/bin/yubikey-touch-detector";
  detector_invocation =
    notification:
    process.invocation detector_program [ ]
    // {
      environment = {
        YUBIKEY_TOUCH_DETECTOR_NOTIFY = if notification then "1" else "";
        YUBIKEY_TOUCH_DETECTOR_NOSOCKET = "";
        YUBIKEY_TOUCH_DETECTOR_NOSSH = "1";
        YUBIKEY_TOUCH_DETECTOR_VERBOSE = "";
      };
    };
  record_programs = record: record.value.arrival.programs;
  record_account = record: record.entry_names.user or null;
  followed_notification = { notification_offers }: notification_offers != [ ];
in
adapter {
  port = ports.flavors.security.tokens.hardware_token;
  name = "yubikey";
  kernel_interfaces = [ "linux" ];
  dependencies = {
    smart_card = type.option (type.adapter smart_card);
    realizations.tokens = type.realizations "tokens" channels.tokens;
    realizations.notifications = type.realizations "notifications" channels.notifications;
  };
  settings = structure "yubikey" {
    notifications = structure.option_field type.boolean;
  };
  realizations = [
    "devices"
    "account_services"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation =
    {
      settings,
      dependencies,
      ...
    }:
    let
      offers = dependencies.realizations.tokens;
      receptions = cymenixos.linux.offer_values offers;
      passphrase_prompts = unique (
        field_values [ "passphrase" "prompts" ] receptions
      );
      passphrase_prompt =
        if passphrase_prompts == [ ] then
          "${console_pinentry}/bin/console-pinentry"
        else
          head passphrase_prompts;
      account_presence = record: record_account record != null;
      shared_records = filter (record: !(account_presence record)) offers;
      account_records = filter account_presence offers;
      accounts = unique (map record_account account_records);
      account_entry =
        account:
        let
          own_record = record: record_account record == account;
        in
        {
          inherit account;
          programs = unique (
            concatMap record_programs (filter own_record account_records)
          );
        };
      account_programs = filter (entry: entry.programs != [ ]) (
        map account_entry accounts
      );
      shared_programs = unique (concatMap record_programs shared_records);
      decryption = decryption_program standalone_server passphrase_prompt;
      arrival_presence = shared_programs != [ ] || account_programs != [ ];
      arrival_program = callPackage ./arrival_program {
        inherit shared_programs account_programs;
      };
      arrival_service = {
        name = "token_arrival";
        invocation = process.invocation (getExe arrival_program) [ ];
      };
      notification =
        if settings.notifications == null then
          followed_notification {
            notification_offers = dependencies.realizations.notifications or [ ];
          }
        else
          settings.notifications;
      smart_card = dependencies.smart_card or null;
      standalone_server =
        if smart_card == null then null else smart_card.standalone_server;
    in
    {
      interface = {
        pkcs11_module = card_module;
        decryption_program = "${decryption}/bin/yubikey_decryption";
        signature = {
          image_program = "${image_signature_program}/bin/yubikey_image_signature";
          file_program = "${file_signature_program}/bin/yubikey_file_signature";
        };
      };
      interface.realization = {
        devices = [
          {
            rules.derivations = [
              yubikey-personalization
              reader_rules
            ];
            rules.files = [ "${libfido2}/etc/udev/rules.d/70-u2f.rules" ];
          }
        ];
        account_services = [
          {
            services.login = optional arrival_presence arrival_service;
            services.graphical_session = [
              {
                name = "yubikey_touch_detector";
                invocation = detector_invocation notification;
              }
            ];
          }
        ];
        root = [
          {
            programs = [
              yubikey-manager
              yubikey-personalization
              yubikey-touch-detector
              yubioath-flutter
              yubico-piv-tool
              age-plugin-yubikey
            ];
            groups = [ "plugdev" ];
            command.programs = [
              age
              age-plugin-yubikey
              libfido2
            ];
            command.variables = [
              {
                name = "PKCS11_MODULE";
                value = card_module;
              }
              {
                name = "PKCS11_CLIENT_MODULE";
                value = card_client_module;
              }
            ];
          }
        ];
      };
    };
}
