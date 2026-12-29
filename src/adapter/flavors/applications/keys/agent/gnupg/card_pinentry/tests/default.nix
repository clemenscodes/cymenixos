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
      display_prompt = "/run/display-pinentry";
    };
  pinentry_text = pinentry_source [ "SUDO_UID" ];
  presence = pattern: match ".*${pattern}.*" pinentry_text != null;
  own_agent_line = "agent_sockets=(\"/run/user/$account_identifier/gnupg/S.gpg-agent\")";
  request_ending = "    *)\n      echo OK\n      ;;\n  esac\n}";
  confirmation_answer =
    "elif [ \"$request_kind\" = CONFIRM ] && " + "[ -z \"$reply_errors\" ]; then";
  error_filter =
    "reply_errors=$(grep '^ERR' \"$reply_file\" | "
    + "grep --invert-match '^ERR 83886254'";
  expiry_filter =
    "grep --quiet --extended-regexp '^ERR (83886142|67108926)' \"$reply_file\"; then\n"
    + "        is_timed_out=yes\n      else\n        echo \"card-pinentry: agent at";
  error_report = "\"\${reply_errors//$'\\n'/ }\" >&2";
  message_silence = "if [ -z \"$answer_line\" ] && [ \"$request_kind\" != MESSAGE ]; then";
  live_agent_line = "if [ -S \"$remote_socket\" ] && agent_answers \"$remote_socket\"; then";
  passphrase_request = "\"GET_PASSPHRASE --data $race_cache $error_text $prompt $description\"";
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
      "every request clears what an agent retains of the race before it asks, so a PIN an agent"
      + " retained never answers for a passphrase";
    outcome = {
      clearance = hasInfix "\"CLEAR_PASSPHRASE $race_cache\" \\\n" pinentry_text;
      option = hasInfix "GET_PASSPHRASE --clear" pinentry_text;
    };
    expectation = {
      clearance = true;
      option = false;
    };
  }
  {
    name =
      "a request asks every agent at once, the account's own, every forwarded one and the agent"
      + " of the location of the card, so a prompt opens at every machine";
    outcome = {
      own = hasInfix own_agent_line pinentry_text;
      forwarded = hasInfix "agent_sockets+=(\"\${remote_sockets[@]}\")" pinentry_text;
      location = hasInfix "agent_sockets+=(\"$CARD_AGENT_SOCKET\")" pinentry_text;
      exclusive = hasInfix "agent_sockets=(\"$CARD_AGENT_SOCKET\")" pinentry_text;
    };
    expectation = {
      own = true;
      forwarded = true;
      location = true;
      exclusive = false;
    };
  }
  {
    name =
      "a window of a card, a message or a confirmation, asks every agent with GET_CONFIRMATION"
      + " beside the pinentry of this machine, as a PIN does, and every request it hands on"
      + " states the mark of the race in PINENTRY_USER_DATA, so the pinentry of the agent that"
      + " receives it shows it on its own machine alone and a window never travels on";
    outcome = {
      requests = hasInfix "GETPIN | CONFIRM | MESSAGE)" pinentry_text;
      confirmation = hasInfix (
        "\"OPTION putenv=PINENTRY_USER_DATA=$race_cache\" \\\n"
        + "          \"GET_CONFIRMATION $description\" /bye"
      ) pinentry_text;
      passphrase = hasInfix (
        "\"OPTION putenv=PINENTRY_USER_DATA=$race_cache\" \\\n"
        + "          \"CLEAR_PASSPHRASE $race_cache\""
      ) pinentry_text;
      exception = hasInfix (
        "[ \"$request_kind\" != GETPIN ]" + " && [ -n \"\${CARD_LOCAL_PINENTRY-}\" ]"
      ) pinentry_text;
      silence = hasInfix request_ending pinentry_text;
    };
    expectation = {
      requests = true;
      confirmation = true;
      passphrase = true;
      exception = false;
      silence = true;
    };
  }
  {
    name =
      "the error of a request, such as a wrong PIN, reaches every agent as the error of its"
      + " request and the pinentry of this machine as SETERROR, and the next request starts"
      + " without it";
    outcome = {
      agent = hasInfix passphrase_request pinentry_text;
      local = hasInfix "echo \"SETERROR $local_error\"" pinentry_text;
      reset = hasInfix "local_error=\"\"\n  error_text=\"X\"" pinentry_text;
    };
    expectation = {
      agent = true;
      local = true;
      reset = true;
    };
  }
  {
    name =
      "a window of a card stays open at every machine until its caller stops it, so an agent"
      + " that answers at once, or the owner who closes one window, closes none of the others";
    outcome = {
      confirmation = hasInfix confirmation_answer pinentry_text;
      silence = hasInfix message_silence pinentry_text;
    };
    expectation = {
      confirmation = true;
      silence = true;
    };
  }
  {
    name =
      "a window of a card opens on the display of the account at this machine itself, with the"
      + " pinentry the agent declares, so it appears even where the agent of this machine runs an"
      + " older card-pinentry, and that agent is not asked again";
    outcome = {
      display = hasInfix "/wayland-[0-9] \\\n" pinentry_text;
      prompt = hasInfix "/run/display-pinentry" pinentry_text;
      exclusion = hasInfix "agent_sockets=(\"\${agent_sockets[@]:1}\")" pinentry_text;
    };
    expectation = {
      display = true;
      prompt = true;
      exclusion = true;
    };
  }
  {
    name =
      "a request whose client marks it as one of the race through PINENTRY_USER_DATA asks its"
      + " own machine alone, so a signature of the race never queues a second window elsewhere";
    outcome = hasInfix (
      "if [ \"\${PINENTRY_USER_DATA-}\" = \"$race_cache\" ]; then\n"
      + "  race_request=yes\n"
    ) pinentry_text;
    expectation = true;
  }
  {
    name =
      "the pinentry answers GETINFO pid with its own process, so a proxy of the agent waits for"
      + " the end of the pinentry and not of a process that never ends";
    outcome = hasInfix "GETINFO\\ pid)\n      echo \"D $$\"\n      echo OK\n" pinentry_text;
    expectation = true;
  }
  {
    name =
      "a confirmation counts as given where its reply contains no error but Unknown option, which"
      + " pinentry-gnome3 sends for an option of the agent it does not know";
    outcome = {
      filter = hasInfix error_filter pinentry_text;
      confirmation = hasInfix confirmation_answer pinentry_text;
    };
    expectation = {
      filter = true;
      confirmation = true;
    };
  }
  {
    name =
      "a window whose time ran out and an agent that waited for another window are asked again and"
      + " are no missing answer, and a report names no Unknown option";
    outcome = {
      expiry = hasInfix expiry_filter pinentry_text;
      report = hasInfix error_report pinentry_text;
    };
    expectation = {
      expiry = true;
      report = true;
    };
  }
  {
    name =
      "a forwarded agent whose socket a session left behind is asked for nothing, so a"
      + " request names no agent that cannot answer";
    outcome = hasInfix live_agent_line pinentry_text;
    expectation = true;
  }
  {
    name =
      "the pin of a card stays at the machine of its agent, and a window that belongs to another"
      + " machine is refused";
    outcome = {
      card = hasInfix "if [ -n \"$race_request\" ] || [ -n \"$card_request\" ]; then" pinentry_text;
      refusal = hasInfix "&& foreign_window; then" pinentry_text;
    };
    expectation = {
      card = true;
      refusal = true;
    };
  }
]
