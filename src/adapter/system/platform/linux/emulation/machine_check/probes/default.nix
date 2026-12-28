{
  bash,
  coreutils,
  diffutils,
  findutils,
  glibc,
  gnugrep,
  lib,
  procps,
  util-linux,
  writeShellApplication,
  writeText,
  core,
  probe_retry_bound,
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
        findutils
        gnugrep
        procps
        util-linux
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
    done < ${text_list "secrets" (map secret_line secrets.published)}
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
        process_name=$(< "/proc/$session_process/comm")
        echo "probe: $variable missing for $account in $process_name $session_process"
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
  hierarchy_directories = [
    "/usr"
    "/etc"
    "/home"
    "/root"
  ];
  hierarchy_words = concatStringsSep " " hierarchy_directories;
  store_program = probe_program "store-reference-probe" ''
    store_directory="/nix/""store/"
    hash_pattern="''${store_directory}[0-9a-z]{32}"
    linked_paths=$(find ${hierarchy_words} /var -type l \
      -lname "$store_directory*" -print 2> /dev/null | head --lines 20)
    if [ -n "$linked_paths" ]; then
      echo "probe: links into the store:"
      echo "$linked_paths"
      exit 1
    fi
    named_paths=$(find ${hierarchy_words} -type f -print0 2> /dev/null |
      xargs --null --max-procs "$(nproc)" --max-args 512 \
        grep --files-with-matches --binary-files=text --no-messages --null-data \
        --extended-regexp "$hash_pattern" | head --lines 20 || true)
    if [ -n "$named_paths" ]; then
      echo "probe: files that name a path of the store:"
      echo "$named_paths"
      exit 1
    fi
  '';
  start_program = probe_program "hierarchy-start-probe" ''
    read -r command_line < /proc/cmdline
    case " $command_line " in
      *" init=/usr/lib/"*) ;;
      *)
        echo "probe: the activation started outside /usr/lib: $command_line"
        exit 1
        ;;
    esac
  '';
  store_protection_program = probe_program "store-protection-probe" ''
    probe_file="/nix/store/.store-protection-probe"
    if touch "$probe_file" 2> /dev/null; then
      rm --force "$probe_file"
      echo "probe: /nix/store takes a write"
      exit 1
    fi
  '';
  store_absence_program = probe_program "store-absence-probe" ''
    for mount_point in /nix/store /nix; do
      if mountpoint --quiet "$mount_point"; then
        if ! umount_text=$(umount --recursive "$mount_point" 2>&1); then
          echo "probe: the store is busy: $umount_text"
          exit 1
        fi
      fi
    done
    if [ -n "$(ls --almost-all /nix/store 2> /dev/null)" ]; then
      echo "probe: /nix/store still has content"
      exit 1
    fi
    mapping_processes=""
    for map_file in /proc/[0-9]*/maps; do
      if grep --quiet --fixed-strings "/nix/""store/" "$map_file" 2> /dev/null; then
        mapping_processes="$mapping_processes ''${map_file%/maps}"
      fi
    done
    if [ -n "$mapping_processes" ]; then
      echo "probe: processes that map the store:$mapping_processes"
      exit 1
    fi
  '';
  resolution_program = writeShellApplication {
    name = "program-resolution-probe";
    runtimeInputs = [
      bash
      coreutils
      findutils
      glibc.bin
      gnugrep
    ];
    text = ''
      resolution_check() {
        for program in "$@"; do
          header=$(head --bytes 4 "$program" | od --address-radix n --format x1 | tr --delete " \n")
          if [ "$header" = 7f454c46 ]; then
            if ldd "$program" 2>&1 | grep --quiet "not found"; then
              echo "$program"
            fi
          elif [ "$(head --bytes 2 "$program")" = "#!" ]; then
            read -r interpreter _ < <(head --lines 1 "$program" | cut --characters 3-)
            if [ ! -x "$interpreter" ]; then
              echo "$program"
            fi
          fi
        done
      }
      export -f resolution_check
      unresolved_programs=$(find -L /usr/bin /usr/sbin -maxdepth 1 -type f -print0 2> /dev/null |
        xargs --null --max-procs "$(nproc)" --max-args 64 \
          bash -c 'resolution_check "$@"' resolution |
        head --lines 20 || true)
      if [ -n "$unresolved_programs" ]; then
        echo "probe: programs without their loader, a library or their interpreter:"
        echo "$unresolved_programs"
        exit 1
      fi
    '';
  };
  resolution_probe = {
    invocation = program_invocation resolution_program;
    expectation = "every program of the hierarchy runs without the store";
    repetition = false;
  };
  store_absence_probe = {
    invocation = program_invocation store_absence_program;
    expectation = "the store unmounted and no process maps it";
    repetition = false;
  };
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
      expectation = "test secrets written";
      repetition = true;
    }
    {
      invocation = program_invocation absence_program;
      expectation = "no systemd process";
      repetition = false;
    }
    {
      invocation = program_invocation start_program;
      expectation = "the activation started below /usr/lib";
      repetition = false;
    }
    {
      invocation = program_invocation store_protection_program;
      expectation = "the store refuses every write";
      repetition = false;
    }
    {
      invocation = program_invocation store_program;
      expectation = "no link and no file of the hierarchy names the store";
      repetition = false;
    }
  ];
  ledger = "/run/machine-probe-failures";
  stated_retry_bound =
    probe: probe.retry_bound or (if probe.repetition then probe_retry_bound else 0);
  probe_invocations = probe: [
    (probe_step {
      inherit ledger;
      inherit (probe) invocation expectation;
      retry_bound = stated_retry_bound probe;
    })
  ];
  readiness_invocations = probe: [
    (probe_step {
      inherit ledger;
      inherit (probe) invocation expectation;
      retry_bound = probe_retry_bound;
    })
  ];
in
{
  invocations = concatLists (
    map readiness_invocations readiness_probes
    ++ map probe_invocations (
      following_probes
      ++ scenario_probes
      ++ machine_probes
      ++ [
        store_absence_probe
        resolution_probe
      ]
    )
    ++ [ [ (probe_summary ledger) ] ]
  );
  success_report = probe_success_report ledger;
}
