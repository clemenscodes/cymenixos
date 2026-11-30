{
  core,
  machine_run,
  packages,
  platform,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    callPackage
    coreutils
    lib
    replaceVarsWith
    ;
  inherit (platform) transition_program;
  inherit (core) process;
  inherit (machine_run) report_invocation rest_invocation successor_step;
  marker_path = "/var/lib/cymenixos-gate/rollback";
  second_text = "[TRANSITION] the transition reached generation 2";
  second_report = report_invocation second_text;
  rollback_witness_text = "[TRANSITION] the rollback reached generation 1";
  rollback_report = report_invocation rollback_witness_text;
  marker_directory = process.invocation "${coreutils}/bin/mkdir" [
    "--parents"
    (dirOf marker_path)
  ];
  marker_touch = process.invocation "${coreutils}/bin/touch" [ marker_path ];
  rollback_text = "rolled back to generation 1";
  switch_report = "the machine switched to generation 2 and ${rollback_text}.";
  quoted_report = text: "\"${text}\"";
  foreign_program = callPackage ./foreign_program { };
  check_script =
    name: replacements:
    replaceVarsWith {
      src = ./${name}.sh;
      inherit replacements;
      isExecutable = true;
    };
  first_pass_check = check_script "first_pass_check" { inherit marker_path; };
  hierarchy_check = check_script "hierarchy_check" { inherit foreign_program; };
  replacement_check = check_script "replacement_check" { };
  first_pass_invocation = program_invocation first_pass_check;
  hierarchy_invocation = program_invocation hierarchy_check;
  replacement_invocation = program_invocation replacement_check;
  cymenixos_program = "${transition_program}/bin/cymenixos";
  cymenixos = arguments: process.invocation cymenixos_program arguments;
  program_invocation = program: process.invocation "${program}" [ ];
  program_service = steps: {
    adapter = "plan";
    output = "console";
    inherit steps;
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
  machine =
    programs:
    platform.machine {
      inherit (machine_run) system;
      flavors = {
        default_flavor = "console";
        console = lib.recursiveUpdate machine_run.console_flavor {
          services.programs = programs;
        };
      };
    };
  second_machine = machine {
    transition_probe = program_service [
      (successor_step "report" second_report [ ])
      (successor_step "replacement" replacement_invocation [ "report" ])
      (successor_step "marker_directory" marker_directory [ ])
      (successor_step "marker" marker_touch [
        "marker_directory"
        "replacement"
      ])
      (successor_step "rollback" (cymenixos [ "roll-back" ]) [ "marker" ])
    ];
  };
  marker_test = process.invocation "${coreutils}/bin/test" [
    "-e"
    marker_path
  ];
  first_machine = machine {
    transition_probe = program_service [
      (successor_step "first_pass" first_pass_invocation [ ])
      (successor_step "hierarchy" hierarchy_invocation [ "first_pass" ])
      (successor_step "switch" (cymenixos [
        "switch"
        "${second_machine.generation}"
      ]) [ "hierarchy" ])
    ];
    rollback_witness = program_service [
      (process.step "marker" marker_test {
        retry = {
          interval.milliseconds = 250;
          time_bound.milliseconds = 15000;
        };
      })
      (successor_step "report" rollback_report [
        "marker"
      ])
    ];
  };
  reports = [
    "the transition reached generation 2"
    "a program built elsewhere runs"
    "the file hierarchy of generation 1 is in place"
    "the switch replaced the edited /etc/hostname"
  ];
  quoted_reports = concatStringsSep " " (map quoted_report reports);
  second_errors = map core.error.description second_machine.errors;
in
if second_machine.errors != [ ] then
  throw (concatStringsSep "\n" second_errors)
else
  machine_run.gate {
    name = "transition";
    machine = first_machine;
    boot_source = "kernel";
    report_tag = "TRANSITION";
    success_report = "the rollback reached generation 1";
    success_commands = ''
      for report in ${quoted_reports}; do
        if ! grep --quiet --text "$report" serial.log; then
          echo "[TRANSITION] the console lacks the report: $report."
          exit 1
        fi
      done
      echo "[TRANSITION] ${switch_report}"
    '';
  }
