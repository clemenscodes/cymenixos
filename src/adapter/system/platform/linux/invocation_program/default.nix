{ packages, process }:
let
  inherit (builtins)
    any
    attrNames
    concatMap
    concatStringsSep
    filter
    replaceStrings
    ;
  inherit (packages) coreutils lib writeShellApplication;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optionalString
    unique
    ;
  program_text =
    {
      name,
      invocations ? [ ],
      handoff ? null,
      rescue ? null,
    }:
    let
      handoffs = if handoff == null then [ ] else [ handoff ];
      every_invocation = invocations ++ handoffs;
      parameter_argument_presence = argument: argument.variant == "kernel_parameter";
      invocation_parameters =
        invocation:
        map (argument: argument.parameter_name) (
          filter parameter_argument_presence (invocation.arguments or [ ])
        );
      parameter_names = unique (concatMap invocation_parameters every_invocation);
      parameter_variable =
        parameter_name:
        "kernel_parameter_${replaceStrings [ "-" "." ] [ "_" "_" ] parameter_name}";
      argument_word =
        argument:
        if argument.variant == "text" then
          escapeShellArg argument.text
        else
          "\"\$${parameter_variable argument.parameter_name}\"";
      argument_text =
        argument:
        if argument.variant == "text" then
          argument.text
        else
          "<${argument.parameter_name}>";
      environment_words =
        environment:
        let
          variable_names = attrNames environment;
          variable_word =
            variable_name:
            escapeShellArg "${variable_name}=${environment.${variable_name}}";
        in
        if variable_names == [ ] then
          [ ]
        else
          [ (escapeShellArg "${coreutils}/bin/env") ] ++ map variable_word variable_names;
      command_words =
        invocation:
        environment_words (invocation.environment or { })
        ++ [ (escapeShellArg invocation.program) ]
        ++ map argument_word (invocation.arguments or [ ]);
      command_description =
        invocation:
        escapeShellArg (
          concatStringsSep " " (
            [ invocation.program ] ++ map argument_text (invocation.arguments or [ ])
          )
        );
      retry_presence = invocation: (invocation.retry or null) != null;
      retry_words =
        invocation:
        let
          inherit (invocation) retry;
        in
        [
          "retried_invocation"
          (escapeShellArg (process.seconds_text retry.interval))
          (toString retry.time_bound.milliseconds)
        ];
      invocation_words =
        invocation:
        (if retry_presence invocation then retry_words invocation else [ ])
        ++ command_words invocation;
      invocation_parameter_text =
        invocation:
        concatMapStrings parameter_text (unique (invocation_parameters invocation));
      invocation_text =
        invocation:
        let
          parameters = invocation_parameter_text invocation;
          words = concatStringsSep " " (invocation_words invocation);
        in
        ''
          ${parameters}step_start="''${EPOCHREALTIME//[!0-9]/}"
          step_announce ${escapeShellArg (baseNameOf invocation.program)}
          if ${words}; then
            step_report ${escapeShellArg (baseNameOf invocation.program)} "$step_start"
          else
            error_report "$?" ${command_description invocation}
          fi
        '';
      handoff_parameters = invocation_parameter_text handoff;
      handoff_words = concatStringsSep " " (command_words handoff);
      handoff_text = optionalString (handoff != null) ''
        ${handoff_parameters}if exec ${handoff_words}; then
          true
        else
          error_report "$?" ${command_description handoff}
        fi
      '';
      rescue_text = optionalString (rescue != null) ''
        exec ${concatStringsSep " " (command_words rescue)}
      '';
      error_presence = every_invocation != [ ];
      error_text = optionalString error_presence ''
        step_announce() {
          if [ -w /dev/kmsg ]; then
            printf '%s: %s started\n' ${escapeShellArg name} "$1" > /dev/kmsg
          fi
        }
        step_report() {
          step_time=$(((''${EPOCHREALTIME//[!0-9]/} - $2) / 100000))
          if [ "$step_time" -ge 10 ]; then
            printf '%s: %s (%s.%ss)\n' ${escapeShellArg name} "$1" "$((step_time / 10))" \
              "$((step_time % 10))" >&2
          fi
        }
        error_report() {
          printf 'error: %s: %s ended with status %s\n' ${escapeShellArg name} "$2" "$1" >&2
          ${rescue_text}exit "$1"
        }
      '';
      retry_text = optionalString (any retry_presence invocations) ''
        retried_invocation() {
          interval="$1"
          time_bound="$2"
          shift 2
          start_time="''${EPOCHREALTIME//[!0-9]/}"
          while true; do
            if "$@"; then
              return 0
            else
              status="$?"
            fi
            elapsed_time=$(((''${EPOCHREALTIME//[!0-9]/} - start_time) / 1000))
            if [ "$elapsed_time" -ge "$time_bound" ]; then
              return "$status"
            fi
            ${escapeShellArg "${coreutils}/bin/sleep"} "$interval"
          done
        }
      '';
      parameter_text =
        parameter_name:
        let
          variable = parameter_variable parameter_name;
        in
        ''
          if ${variable}="$(kernel_parameter_value ${escapeShellArg parameter_name})"; then
            true
          else
            error_report 1 ${escapeShellArg "<${parameter_name}> of the command line of the kernel"}
          fi
        '';
      kernel_parameter_function = ''
        kernel_parameter_value() {
          parameter_presence=1
          read -r -a kernel_parameters < /proc/cmdline
          for kernel_parameter in "''${kernel_parameters[@]}"; do
            if [ "''${kernel_parameter%%=*}" = "$1" ]; then
              parameter_value="''${kernel_parameter#*=}"
              parameter_presence=0
            fi
          done
          if [ "$parameter_presence" -eq 0 ]; then
            printf '%s' "$parameter_value"
          fi
          return "$parameter_presence"
        }
      '';
      kernel_parameter_text = optionalString (
        parameter_names != [ ]
      ) kernel_parameter_function;
    in
    concatStringsSep "" [
      error_text
      retry_text
      kernel_parameter_text
      (concatMapStrings invocation_text invocations)
      handoff_text
    ];
  executable =
    arguments:
    let
      program = writeShellApplication {
        inherit (arguments) name;
        text = program_text arguments;
        excludeShellChecks = [ "SC2016" ];
      };
    in
    "${program}/bin/${arguments.name}";
in
{
  text = program_text;
  inherit executable;
}
