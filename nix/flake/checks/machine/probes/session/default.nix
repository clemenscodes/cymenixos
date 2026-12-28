{
  core,
  coreutils,
  emulation,
  gnugrep,
  lib,
  platform,
  procps,
  writeShellApplication,
  suspension_program,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (core) process;
  inherit (platform.packages) cymenixos elogind polkit;
  inherit (emulation)
    probe_retry_bound
    rest_invocation
    ;
  texts = {
    hyprland = "hyprland running for alice";
    elogind = "elogind knows session of alice";
    state = "elogind state only below /run/elogind";
    authorization = "polkit responding";
    actions = "login actions present";
    grant = "grants of alice effective";
    rights = "rights of alice listed by cymenixos";
  };
  hyprland_probe = process.invocation "${procps}/bin/pgrep" [
    "--uid"
    "alice"
    "Hyprland"
  ];
  elogind_probe = process.invocation "${elogind}/bin/loginctl" [
    "show-user"
    "alice"
  ];
  state_program = writeShellApplication {
    name = "state-probe";
    text = ''
      if [ ! -d /run/elogind/sessions ]; then
        exit 1
      fi
      if [ -e /run/systemd ]; then
        exit 1
      fi
    '';
  };
  state_probe = process.invocation "${state_program}/bin/state-probe" [ ];
  authorization_probe = process.invocation "${polkit.bin}/bin/pkaction" [
    "--action-id"
    "org.freedesktop.login1.power-off"
  ];
  action_probe = process.invocation "${coreutils}/bin/test" [
    "-x"
    suspension_program
  ];
  grant_program = writeShellApplication {
    name = "grant-probe";
    runtimeInputs = [
      procps
      polkit.bin
    ];
    text = ''
      session_process=$(pgrep --uid alice --oldest Hyprland)
      pkcheck --action-id org.freedesktop.login1.reboot --process "$session_process"
      if pkcheck --action-id org.freedesktop.login1.power-off --process "$session_process"; then
        echo "probe: power-off allowed for alice"
        exit 1
      else
        refusal_status=$?
      fi
      if [ "$refusal_status" != 1 ]; then
        echo "probe: pkcheck of power-off status $refusal_status"
        exit 1
      fi
    '';
  };
  grant_probe = process.invocation "${grant_program}/bin/grant-probe" [ ];
  session_condition = "in an active local session";
  rights_lines = [
    (concatStringsSep ", " [
      "cymenixos: account alice: graphics.use"
      "own grant"
      session_condition
      "by session_access_control_list"
    ])
    (concatStringsSep ", " [
      "cymenixos: account alice: power.reboot"
      "own grant"
      session_condition
      "by polkit_rule"
    ])
  ];
  rights_program = writeShellApplication {
    name = "rights-probe";
    runtimeInputs = [
      gnugrep
      cymenixos
    ];
    text = ''
      rights=$(cymenixos rights alice)
      echo "$rights"
      for line in ${lib.escapeShellArgs rights_lines}; do
        if ! grep --fixed-strings --line-regexp --quiet "$line" <<< "$rights"; then
          exit 1
        fi
      done
    '';
  };
  rights_probe = process.invocation "${rights_program}/bin/rights-probe" [ ];
  ledger = "/run/session-probe-failures";
  step =
    invocation: expectation: retry_bound:
    emulation.probe_step {
      inherit
        ledger
        invocation
        expectation
        retry_bound
        ;
    };
  record = invocation: expectation: retry_bound: {
    inherit invocation expectation retry_bound;
  };
  records = [
    (record hyprland_probe texts.hyprland probe_retry_bound)
    (record emulation.login_service_wait "login service on the bus"
      probe_retry_bound
    )
    (record elogind_probe texts.elogind 0)
    (record state_probe texts.state 0)
    (record authorization_probe texts.authorization probe_retry_bound)
    (record action_probe texts.actions 0)
    (record grant_probe texts.grant 0)
    (record rights_probe texts.rights 0)
  ];
  record_step =
    stated: step stated.invocation stated.expectation stated.retry_bound;
  probe_invocations = map record_step records ++ [
    (emulation.probe_summary ledger)
  ];
in
{
  inherit ledger records;
  program = {
    adapter = "shell";
    output = "console";
    invocations = probe_invocations;
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
}
