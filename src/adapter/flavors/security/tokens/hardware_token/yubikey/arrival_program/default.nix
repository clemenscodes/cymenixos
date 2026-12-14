{
  coreutils,
  lib,
  writeShellApplication,
  shared_programs,
  account_programs,
}:
let
  inherit (builtins) readFile;
  inherit (lib) concatMapStrings concatMapStringsSep escapeShellArg;
  program_words = programs: concatMapStringsSep " " escapeShellArg programs;
  account_case =
    account_entry:
    let
      account_name = escapeShellArg account_entry.account;
      account_words = program_words account_entry.programs;
    in
    "  ${account_name}) arrival_programs+=(${account_words}) ;;\n";
  account_table =
    "arrival_programs=(${program_words shared_programs})\n"
    + "case \"$(id --user --name)\" in\n"
    + concatMapStrings account_case account_programs
    + "esac\n";
in
writeShellApplication {
  name = "token-arrival";
  runtimeInputs = [ coreutils ];
  text = account_table + readFile ./token_arrival.sh;
}
