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
    report_invocation
    rest_invocation
    retried_step
    successor_step
    ;
  report_text = text: report_invocation "probe: ${text}";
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
  probe_steps = [
    (retried_step "hyprland" hyprland_probe [ ])
    (successor_step "hyprland_report" (report_text texts.hyprland) [ "hyprland" ])
    (successor_step "elogind" elogind_probe [ "hyprland_report" ])
    (successor_step "elogind_report" (report_text texts.elogind) [ "elogind" ])
    (successor_step "state" state_probe [ "elogind_report" ])
    (successor_step "state_report" (report_text texts.state) [ "state" ])
    (successor_step "authorization" authorization_probe [ "state_report" ])
    (successor_step "authorization_report" (report_text texts.authorization) [
      "authorization"
    ])
    (successor_step "actions" action_probe [ "authorization_report" ])
    (successor_step "action_report" (report_text texts.actions) [ "actions" ])
    (successor_step "grant" grant_probe [ "action_report" ])
    (successor_step "grant_report" (report_text texts.grant) [ "grant" ])
    (successor_step "rights" rights_probe [ "grant_report" ])
    (successor_step "rights_report" (report_text texts.rights) [ "rights" ])
  ];
in
{
  reports = map (text: "probe: ${text}") (builtins.attrValues texts);
  program = {
    adapter = "plan";
    output = "console";
    steps = probe_steps;
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
}
