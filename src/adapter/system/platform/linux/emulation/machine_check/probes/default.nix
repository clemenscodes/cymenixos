{
  coreutils,
  diffutils,
  gnugrep,
  lib,
  procps,
  writeShellApplication,
  writeText,
  core,
  probe_step,
  probe_summary,
  probe_success_report,
  realization_offers,
  channels,
}:
{
  machine,
  flavor,
  account,
  scenario_probes ? [ ],
  secrets,
  persisted_directories,
}:
let
  inherit (builtins)
    attrNames
    concatLists
    concatMap
    concatStringsSep
    filter
    lessThan
    match
    sort
    ;
  inherit (lib)
    concatStrings
    escapeShellArg
    getExe
    hasPrefix
    ;
  inherit (core) process;
  records =
    channel:
    (realization_offers {
      inherit (machine) outcome;
      inherit channel;
      structure = channels.${channel};
      entries = { inherit flavor; };
    }).records;
  flavor_presence = record: (record.entry_names.flavor or flavor) == flavor;
  record_probes = record: record.value.probes or [ ];
  account_presence = record: (record.entry_names.user or null) == account;
  machine_records = filter flavor_presence (records "probes");
  account_records = filter account_presence (
    filter flavor_presence (records "home")
  );
  name_order = first: second: lessThan first.name second.name;
  offered_probes = sort name_order (
    concatMap record_probes (machine_records ++ account_records)
  );
  readiness_probes = filter (probe: probe.readiness) offered_probes;
  following_probes = filter (probe: !probe.readiness) offered_probes;
  line_text = line: "${line}\n";
  text_list = name: lines: writeText name (concatStrings (map line_text lines));
  probe_program =
    name: text:
    writeShellApplication {
      inherit name text;
      runtimeInputs = [
        coreutils
        diffutils
        gnugrep
        procps
      ];
    };
  homes = machine.homes.${flavor} or { };
  persisted_path = directory: directory.path;
  home_entry_path = entry: entry.path;
  home_line =
    account:
    let
      home_prefix = "/home/${account}/";
      persisted_paths = filter (hasPrefix home_prefix) (
        map persisted_path persisted_directories
      );
      entry_paths = map home_entry_path (homes.${account}.entries or [ ]);
    in
    map (path: "${account} ${path}") (entry_paths ++ persisted_paths);
  home_program = probe_program "home-probe" ''
    while read -r account path; do
      if [ ! -e "$path" ] && [ ! -L "$path" ]; then
        echo "probe: $path missing in home of $account"
        exit 1
      fi
      owner=$(stat --format %U "$path")
      if [ "$owner" != "$account" ]; then
        echo "probe: $path owned by $owner"
        exit 1
      fi
    done < ${text_list "home-paths" (concatMap home_line (attrNames homes))}
  '';
  secret_line =
    record:
    concatStringsSep " " [
      record.path
      record.owner
      record.mode
      record.plain
    ];
  secret_program = probe_program "secret-probe" ''
    while read -r secret_file owner mode plain; do
      record=$(stat --dereference --format "%U %a" "$secret_file")
      if [ "$record" != "$owner ''${mode#0}" ]; then
        echo "probe: the secret $secret_file is $record"
        exit 1
      fi
      if ! cmp --quiet "$secret_file" "$plain"; then
        echo "probe: the secret $secret_file has a wrong value"
        exit 1
      fi
    done < ${text_list "secrets" (map secret_line secrets.placed)}
    while read -r provision_file mode; do
      record=$(stat --format "%U %a %s" "$provision_file")
      if [ "''${record% *}" != "root ''${mode#0}" ] || [ "''${record##* }" -eq 0 ]; then
        echo "probe: $provision_file is $record"
        exit 1
      fi
    done < ${
      text_list "provisions" (
        map (record: "${record.path} ${record.mode}") secrets.provided
      )
    }
  '';
  plain_presence =
    variable:
    (variable.separator or null) == null && match ".*[$].*" variable.value == null;
  record_variables = record: record.value.session.variables or [ ];
  session_variables = filter plain_presence (
    concatMap record_variables account_records
  );
  variable_line = variable: "${variable.name}=${variable.value}";
  variables_program = probe_program "session-variables-probe" ''
    account=${escapeShellArg (toString account)}
    session_process=""
    mapfile -t processes < <(pgrep --uid "$account")
    for process in "''${processes[@]}"; do
      if tr '\0' '\n' < "/proc/$process/environ" |
        grep --quiet --extended-regexp '^(WAYLAND_)?DISPLAY='; then
        session_process=$process
        break
      fi
    done
    if [ -z "$session_process" ]; then
      echo "probe: no process of $account has a display"
      exit 1
    fi
    session_environment=$(tr '\0' '\n' < "/proc/$session_process/environ")
    while IFS= read -r variable; do
      if [ -n "$variable" ] && ! grep --quiet --fixed-strings --line-regexp -- "$variable" \
        <<< "$session_environment"; then
        echo "probe: $variable missing for $account"
        exit 1
      fi
    done < ${text_list "session-variables" (map variable_line session_variables)}
  '';
  absence_program = probe_program "service-manager-absence-probe" ''
    if pgrep --quiet systemd; then
      echo "probe: systemd process running"
      exit 1
    fi
  '';
  program_invocation = program: process.invocation (getExe program) [ ];
  variables_probes =
    if account == null then
      [ ]
    else
      [
        {
          invocation = program_invocation variables_program;
          expectation = "session variables set for ${account}";
          repetition = true;
        }
      ];
  machine_probes = variables_probes ++ [
    {
      invocation = program_invocation home_program;
      expectation = "every home file owned by its account";
      repetition = true;
    }
    {
      invocation = program_invocation secret_program;
      expectation = "test secrets placed";
      repetition = true;
    }
    {
      invocation = program_invocation absence_program;
      expectation = "no systemd process";
      repetition = false;
    }
  ];
  ledger = "/run/machine-probe-failures";
  probe_retry_bound =
    probe: probe.retry_bound or (if probe.repetition then 15000 else 0);
  probe_invocations = probe: [
    (probe_step {
      inherit ledger;
      inherit (probe) invocation expectation;
      retry_bound = probe_retry_bound probe;
    })
  ];
  readiness_invocations = probe: [
    (probe_step {
      inherit ledger;
      inherit (probe) invocation expectation;
      retry_bound = 90000;
    })
  ];
in
{
  invocations = concatLists (
    map readiness_invocations readiness_probes
    ++ map probe_invocations (following_probes ++ scenario_probes ++ machine_probes)
    ++ [ [ (probe_summary ledger) ] ]
  );
  success_report = probe_success_report;
}
