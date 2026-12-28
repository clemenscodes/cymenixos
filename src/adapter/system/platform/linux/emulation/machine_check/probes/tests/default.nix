{
  core,
  nixpkgs,
  emulation,
}:
let
  inherit (builtins)
    baseNameOf
    elemAt
    filter
    match
    replaceStrings
    ;
  inherit (nixpkgs.lib) allUnique any last;
  console_error_reports = import ../../../console_errors;
  bracket_pattern =
    replaceStrings
      [ "\\[" "\\]" "\\(" "\\)" ]
      [ "[[]" "[]]" "[(]" "[)]" ];
  error_presence =
    line:
    any (
      pattern: match ".*(${bracket_pattern pattern}).*" line != null
    ) console_error_reports;
  success_reports = map emulation.probe_success_report [
    "/run/machine-probe-failures"
    "/run/session-probe-failures"
    "/run/login-probe-failures"
  ];
  offer = expectation: readiness: {
    inherit expectation readiness;
    name = expectation;
    repetition = true;
    invocation = core.process.invocation "/probe" [ ];
  };
  channel_records = {
    probes = [
      {
        value.probes = [
          (offer "pool on its devices" false)
          (offer "session running for alice" true)
        ];
      }
    ];
    home = [
      {
        entry_names.user = "alice";
        value.probes = [ (offer "panel running for alice" false) ];
      }
      {
        entry_names.user = "bob";
        value.probes = [ (offer "panel running for bob" false) ];
      }
    ];
  };
  probe_sequence = nixpkgs.callPackage ../. {
    inherit core;
    inherit (emulation)
      probe_retry_bound
      probe_step
      probe_summary
      probe_success_report
      ;
    channels = {
      probes = { };
      home = { };
    };
    realization_offers = arguments: {
      records = channel_records.${arguments.channel};
    };
  };
  sequence = probe_sequence {
    machine = {
      outcome = { };
      homes.desktop.alice.entries = [ ];
    };
    flavor = "desktop";
    account = "alice";
    secrets = {
      published = [ ];
      provided = [ ];
    };
    persisted_directories = [ ];
  };
  program_name = invocation: baseNameOf invocation.program;
  step_presence = invocation: program_name invocation == "probe-step";
  steps = filter step_presence sequence.invocations;
  argument = position: invocation: (elemAt invocation.arguments position).text;
  expectations = map (argument 3) steps;
  retry_bounds = map (argument 2) steps;
in
[
  {
    name =
      "the check runs the probes of readiness first, then every other offered probe of the"
      + " machine and of its account by name, then its own, unmounts the store and proves"
      + " last that every program resolves without it";
    outcome = expectations;
    expectation = [
      "session running for alice"
      "panel running for alice"
      "pool on its devices"
      "session variables set for alice"
      "every home file owned by its account"
      "test secrets written"
      "no systemd process"
      "the activation started below /usr/lib"
      "the store refuses every write"
      "no link and no file of the hierarchy names the store"
      "the store unmounted and no process maps it"
      "every program of the hierarchy runs without the store"
    ];
  }
  {
    name =
      "every probe is a step that reports its failure and lets the sequence go on, so a probe"
      + " that fails in the middle never stops the probes after it, and the sequence ends with"
      + " the summary of every failure";
    outcome = {
      programs = map program_name sequence.invocations;
      summary = program_name (last sequence.invocations);
      inherit (sequence) success_report;
    };
    expectation = {
      programs = [
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-step"
        "probe-summary"
      ];
      summary = "probe-summary";
      success_report = "probe: every probe of machine passed";
    };
  }
  {
    name =
      "every service of probes reports its success in a line of its own that no pattern of an"
      + " error matches, so a gate waits for the service it means and no success ends its boot";
    outcome = {
      errors = filter error_presence success_reports;
      distinction = allUnique success_reports;
      error_line = error_presence "probe: 2 failures";
    };
    expectation = {
      errors = [ ];
      distinction = true;
      error_line = true;
    };
  }
  {
    name =
      "a probe with repetition waits up to 300 seconds, a bound against a deadlock that no load"
      + " of the host reaches, and a probe without repetition tries once";
    outcome = retry_bounds;
    expectation = [
      "300000"
      "300000"
      "300000"
      "300000"
      "300000"
      "300000"
      "0"
      "0"
      "0"
      "0"
      "0"
      "0"
    ];
  }
]
