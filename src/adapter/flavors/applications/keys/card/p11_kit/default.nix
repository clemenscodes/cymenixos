{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    coreutils
    lib
    p11-kit
    writeShellApplication
    ;
  inherit (builtins) attrNames filter head;
  inherit (lib) getExe optional optionals;
  inherit (structure) option_field;
  card_server = writeShellApplication {
    name = "card-server";
    runtimeInputs = [
      coreutils
      p11-kit.bin
    ];
    text = ''
      server_directory="/run/user/$(id -u)/p11-kit"
      install --directory --mode 0700 "$server_directory"
      rm --force "$server_directory/pkcs11"
      exec p11-kit server --foreground \
        --name "$server_directory/pkcs11" "$@"
    '';
  };
  provider_arguments =
    provider:
    optionals (provider != null) [
      "--provider"
      provider
    ];
  token_provider =
    tokens:
    let
      token_module = name: tokens.${name}.pkcs11_module;
      module_presence = module: module != null;
      modules = filter module_presence (map token_module (attrNames tokens));
    in
    if modules == [ ] then null else head modules;
  forwarded_directories = writeShellApplication {
    name = "card-forwarded-directories";
    runtimeInputs = [ coreutils ];
    text = ''
      for card_name in "$@"; do
        install --directory --mode 0700 "/run/user/$(id -u)/p11-kit-remote/$card_name"
      done
      exec sleep infinity
    '';
  };
in
adapter {
  port = ports.flavors.applications.keys.card;
  name = "p11_kit";
  realizations = [
    "home"
    "services"
  ];
  required_realizations = [ "services" ];
  kernel_interfaces = [ "linux" ];
  settings = structure "p11_kit" {
    provider = option_field type.text;
    server_scope = structure.field (type.enumeration [
      "account"
      "machine"
    ]) { default = "account"; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      provider =
        if settings.provider == null then
          token_provider dependencies.hardware_tokens
        else
          settings.provider;
      token = if node.token == null then "pkcs11:" else node.token;
      server_arguments = provider_arguments provider ++ [ token ];
      forwarded_cards = node.forwardings.origins;
      server_service = {
        name = "card_server";
        invocation = process.invocation (getExe card_server) server_arguments;
      };
      directory_service = {
        name = "card_forwarded_directories";
        invocation = process.invocation (getExe forwarded_directories) forwarded_cards;
      };
      machine_scope = settings.server_scope == "machine";
      login_services = optionals (!machine_scope) (
        [ server_service ] ++ optional (forwarded_cards != [ ]) directory_service
      );
      machine_service = server_service // {
        log.name = "card_server";
      };
    in
    {
      interface.sockets = {
        local_path = "p11-kit/pkcs11";
        forwarding_directory = "p11-kit-remote";
      };
      interface.realization = {
        home = optional (login_services != [ ]) {
          session.services.login = login_services;
        };
        services = optional machine_scope { services = [ machine_service ]; };
      };
    };
}
