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
    ;
  inherit (nixpkgs.lib) last;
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
    inherit (emulation) probe_step probe_summary probe_success_report;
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
      placed = [ ];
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
      "test secrets placed"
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
      success_report = "probe: every probe of the ledger /run/machine-probe-failures passed";
    };
  }
  {
    name =
      "a probe of readiness waits up to 90 seconds for the desktop that follows the activation,"
      + " every other probe up to 15 seconds, and a probe without repetition tries once";
    outcome = retry_bounds;
    expectation = [
      "90000"
      "15000"
      "15000"
      "15000"
      "15000"
      "15000"
      "0"
      "0"
      "0"
      "0"
      "0"
      "0"
    ];
  }
]
