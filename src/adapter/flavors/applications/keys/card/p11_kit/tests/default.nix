{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  inherit (builtins) filter head;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  card_instance =
    applications:
    fixture.instance {
      applications = applications // {
        keys.card.adapter = "p11_kit";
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
  forwarded_instance = card_instance {
    remote.shell = {
      adapter = [ "openssh" ];
      hosts = {
        amaru.address = "192.0.2.1";
        oro.address = "192.0.2.2";
      };
    };
  };
in
[
  {
    name = "p11_kit without aliases of SSH serves the card here alone";
    outcome = map service_name (login_services (card_instance { }));
    expectation = [ "card_server" ];
  }
  {
    name = "p11_kit prepares the directory of the card of every alias of SSH at each login";
    outcome = directory_arguments forwarded_instance;
    expectation = [
      "amaru"
      "oro"
    ];
  }
]
