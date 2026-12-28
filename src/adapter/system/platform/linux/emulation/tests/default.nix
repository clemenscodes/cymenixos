{ platform }:
let
  inherit (builtins)
    baseNameOf
    filter
    match
    ;
  inherit (platform.emulation)
    card_emulator
    machine_emulator
    report_invocation
    report_program
    report_script
    storage_fingerprint
    ;
  report = report_invocation "probe: report";
  ring_input = input: match ".*liburing.*" "${input}" != null;
  ring_inputs = emulator: filter ring_input emulator.buildInputs;
  argument_text = argument: argument.text;
  manifest_entry = path: digest: {
    inherit path digest;
    adapter_name = "adapter";
    adapter_cost = "reboot";
  };
  storage_manifest = swap_digest: persistence_digest: partition_digest: [
    (manifest_entry [ "system" "storage" ] "storage")
    (manifest_entry [ "system" "storage" "pools" "system" ] partition_digest)
    (manifest_entry [ "system" "storage" "swap" ] swap_digest)
    (manifest_entry [ "system" "storage" "persistence" ] persistence_digest)
    (manifest_entry [ "flavors" "desktop" "base" "userland" ] "userland")
  ];
  declared_fingerprint = storage_fingerprint (
    storage_manifest "swap" "retained" "luks"
  );
  reopening_pattern = ''.*until printf '%s\\n' "\$report" > /dev/console; do.*'';
in
[
  {
    name = "a report runs the program that writes it to the console";
    outcome = {
      inherit (report) program;
      arguments = map argument_text report.arguments;
    };
    expectation = {
      program = report_program;
      arguments = [ "probe: report" ];
    };
  }
  {
    name =
      "a report opens the console anew for every attempt, so the hangup "
      + "of the console by agetty loses no report";
    outcome = match reopening_pattern report_script != null;
    expectation = true;
  }
  {
    name =
      "the fingerprint of the storage of a window stays the same when only the swap "
      + "or the persistence changes, so the disk retains its store";
    outcome = storage_fingerprint (
      storage_manifest "larger swap" "more retained" "luks"
    );
    expectation = declared_fingerprint;
  }
  {
    name =
      "the fingerprint of the storage of a window changes with a partition, so the "
      + "window writes the disk anew";
    outcome =
      storage_fingerprint (storage_manifest "swap" "retained" "plaintext")
      != declared_fingerprint;
    expectation = true;
  }
  {
    name =
      "the login program waits, retried, for the system bus and the name of elogind on it, and"
      + " only then asks loginctl once, so no premature error of the bus reaches the console";
    outcome = map (invocation: {
      program = baseNameOf invocation.program;
      retried = invocation ? retry;
    }) (platform.emulation.login_program "bob" "tty3").invocations;
    expectation = [
      {
        program = "login-service-wait";
        retried = true;
      }
      {
        program = "loginctl";
        retried = false;
      }
    ];
  }
  {
    name = "the QEMU of a gate has no io_uring, whose loop leaves the console of a start silent";
    outcome = map ring_inputs [
      machine_emulator
      card_emulator
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
]
