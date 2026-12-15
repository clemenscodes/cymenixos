{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos.packages.lib) hasInfix;
  pinentry_source =
    identifier_variables:
    import ../. {
      packages = cymenixos.packages // {
        writeShellApplication = program: program.text;
      };
      inherit identifier_variables;
    };
  pinentry_text = pinentry_source [ "SUDO_UID" ];
  presence = pattern: match ".*${pattern}.*" pinentry_text != null;
  survivor_pattern =
    "if [[] -d \"/proc/[$]stopped_pid\" []]; then\n"
    + " *echo \"card-pinentry: process";
  identifier_line =
    identifier_variables:
    let
      text = pinentry_source identifier_variables;
      line_presence = line: hasInfix line text;
    in
    {
      elevations = line_presence "account_identifier=\"\${SUDO_UID:-\${DOAS_UID:-$(id -u)}}\"";
      account = line_presence "account_identifier=\"$(id -u)\"";
    };
in
[
  {
    name =
      "a request of a race that already ended stops in silence, and only a request that still"
      + " runs and refuses its stop is named";
    outcome = {
      capture = presence "if ! stop_text=[$][(]kill \"[$]stopped_pid\" 2>&1[)]; then";
      survivor = presence survivor_pattern;
      noise = presence "ended before its stop";
    };
    expectation = {
      capture = true;
      survivor = true;
      noise = false;
    };
  }
  {
    name =
      "the account is the account the variable of each elevation names, in their order, "
      + "else the account that runs the program";
    outcome = {
      elevations = identifier_line [
        "SUDO_UID"
        "DOAS_UID"
      ];
      account = identifier_line [ ];
    };
    expectation = {
      elevations = {
        elevations = true;
        account = false;
      };
      account = {
        elevations = false;
        account = true;
      };
    };
  }
  {
    name =
      "every request clears what an agent keeps of the race before it asks, so a PIN an agent"
      + " kept never answers for a passphrase";
    outcome = {
      clearance = hasInfix "\"CLEAR_PASSPHRASE $race_cache\" \\\n" pinentry_text;
      option = hasInfix "--clear" pinentry_text;
    };
    expectation = {
      clearance = true;
      option = false;
    };
  }
  {
    name =
      "a request asks every agent at once, the account's own, every forwarded one and the agent"
      + " of the place of the card, so a prompt opens at every machine";
    outcome = {
      own = hasInfix "agent_sockets=(\"/run/user/$account_identifier/gnupg/S.gpg-agent\")" pinentry_text;
      forwarded = hasInfix "agent_sockets+=(\"\${remote_sockets[@]}\")" pinentry_text;
      place = hasInfix "agent_sockets+=(\"$CARD_AGENT_SOCKET\")" pinentry_text;
      exclusive = hasInfix "agent_sockets=(\"$CARD_AGENT_SOCKET\")" pinentry_text;
    };
    expectation = {
      own = true;
      forwarded = true;
      place = true;
      exclusive = false;
    };
  }
]
