{ cymenixos }:
let
  card = import ../. { inherit cymenixos; };
  inherit (cymenixos) filling type;
  settings = filling {
    type = card.settings;
    value = { };
  };
in
[
  {
    name = "the card serves every token by default";
    outcome = settings.token;
    expectation = "pkcs11:";
  }
  {
    name = "the card forwards from no origin by default";
    outcome = settings.forwardings.origins;
    expectation = [ ];
  }
  {
    name = "the interface of the card states its sockets";
    outcome = type.errors {
      type = card.interface;
      value.sockets = {
        local = "p11-kit/pkcs11";
        forwarding_directory = "p11-kit-remote";
      };
    };
    expectation = [ ];
  }
  {
    name = "the card reads every hardware token of the flavor";
    outcome =
      card.dependencies.hardware_tokens == type.map (
        type.adapter cymenixos.tree.ports.flavors.security.tokens.hardware_token
      );
    expectation = true;
  }
]
