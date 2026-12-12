{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling;
  inherit (builtins) filter head;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  card_instance = declared_instance { };
  declared_instance =
    card: applications:
    fixture.instance {
      applications = applications // {
        keys.card = {
          adapter = "p11_kit";
        }
        // card;
      };
      key = "keys.card";
      alice = { };
      user = "alice";
    };
  service_name = service: service.name;
  argument_text = argument: argument.text;
  login_services =
    role_instance:
    contribution.values [
      "session"
      "services"
      "login"
    ] role_instance.contributions;
  directory_arguments =
    role_instance:
    let
      directory_presence = service: service.name == "card_forwarded_directories";
      directory_service = head (
        filter directory_presence (login_services role_instance)
      );
    in
    map argument_text directory_service.invocation.arguments;
  server_arguments =
    role_instance:
    let
      server_presence = service: service.name == "card_server";
      server_service = head (filter server_presence (login_services role_instance));
    in
    map argument_text server_service.invocation.arguments;
  token = "pkcs11:model=YubiKey%20YK5";
  provider = "/nix/store/provider/lib/libykcs11.so";
  token_instance = declared_instance {
    inherit token;
    adapters.p11_kit = { inherit provider; };
  } { };
  forwarded_instance = declared_instance {
    forwardings.origins = [
      "amaru"
      "oro"
    ];
  } { };
  token_arguments =
    {
      settings_value ? { },
      hardware_tokens ? { },
    }:
    let
      outcome = p11_kit.implementation {
        node = filling {
          type = p11_kit.port.settings;
          value = { };
        };
        settings = filling {
          type = p11_kit.settings;
          value = settings_value;
        };
        entries.adapter = "p11_kit";
        dependencies = { inherit hardware_tokens; };
      };
      services = contribution.values [ "session" "services" "login" ] (
        fixture.implementation_values outcome
      );
    in
    map argument_text (head services).invocation.arguments;
  p11_kit =
    cymenixos.tree.nodes."flavors/applications/keys/card".adapters.p11_kit;
  token_module = "/nix/store/token/lib/libykcs11.so";
  module_token.yubikey.pkcs11_module = token_module;
in
[
  {
    name = "p11_kit without origins serves the card here alone";
    outcome = map service_name (login_services (card_instance { }));
    expectation = [ "card_server" ];
  }
  {
    name = "p11_kit prepares the directory of the card of every origin at each login";
    outcome = directory_arguments forwarded_instance;
    expectation = [
      "amaru"
      "oro"
    ];
  }
  {
    name = "p11_kit serves every token of the modules p11-kit registers by default";
    outcome = server_arguments (card_instance { });
    expectation = [ "pkcs11:" ];
  }
  {
    name = "p11_kit serves the declared token through the declared provider";
    outcome = server_arguments token_instance;
    expectation = [
      "--provider"
      provider
      token
    ];
  }
  {
    name = "p11_kit serves the card through the module of PKCS#11 of a hardware token";
    outcome = token_arguments { hardware_tokens = module_token; };
    expectation = [
      "--provider"
      token_module
      "pkcs11:"
    ];
  }
  {
    name = "a stated provider of p11_kit wins over the module of a hardware token";
    outcome = token_arguments {
      hardware_tokens = module_token;
      settings_value = { inherit provider; };
    };
    expectation = [
      "--provider"
      provider
      "pkcs11:"
    ];
  }
  {
    name = "p11_kit names no provider without a hardware token that offers a module";
    outcome = token_arguments {
      hardware_tokens.other.pkcs11_module = null;
    };
    expectation = [ "pkcs11:" ];
  }
  {
    name = "the interface of p11_kit states its socket and the directory of forwarded cards";
    outcome = (card_instance { }).interface.sockets;
    expectation = {
      local = "p11-kit/pkcs11";
      forwarding_directory = "p11-kit-remote";
    };
  }
]
