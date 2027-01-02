{
  bash,
  core,
  coreutils,
  cymenixos_program,
  gnugrep,
  lib,
  libfido2,
  nix,
  util-linux,
  writeShellApplication,
  report_program,
  rest_invocation,
  console_flavor,
  test_pinentry,
}:
{
  machine,
  passphrase,
  firmware_image ? null,
}:
let
  inherit (builtins) baseNameOf storeDir unsafeDiscardStringContext;
  inherit (core) process;
  inherit (lib)
    escapeShellArg
    getExe
    optionalString
    ;
  unlocking = machine.outcome.interfaces."system.storage.unlocking" or null;
  enrollment =
    if unlocking == null then
      null
    else
      (unlocking.installation or { }).enrollment or null;
  card = if enrollment == null then null else builtins.head enrollment.cards;
  firmware_source =
    if firmware_image != null then
      firmware_image
    else if (enrollment.firmware or null) == null then
      null
    else
      enrollment.firmware.source;
  pinentry = getExe (test_pinentry passphrase);
  firmware_arguments = optionalString (firmware_source != null) (
    "--firmware-image ${escapeShellArg firmware_source}"
    + " --firmware-measurement ${enrollment.firmware.measurement}"
  );
  store_name = package: baseNameOf (unsafeDiscardStringContext "${package}");
  generation_name = store_name machine.generation;
  closure_name = store_name machine.generation.closure;
  enrollment_text = ''
    attempt=0
    until [ -n "$(fido2-token -L)" ]; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 20 ]; then
        error_report "no card"
      fi
      sleep 0.5
    done
    PINENTRY_PROGRAM=${pinentry} ${cymenixos_program}/bin/cymenixos enroll \
      --salt ${escapeShellArg card.salt} \
      --relying-party ${escapeShellArg card.relying_party} \
      ${firmware_arguments} \
      --output /run/derived || error_report "enroll status $?"
  '';
  passphrase_text = ''
    printf '%s\n' ${escapeShellArg passphrase} > /run/derived
  '';
  key_text =
    if card != null then
      enrollment_text
    else if unlocking != null then
      passphrase_text
    else
      "";
  key_arguments = optionalString (
    unlocking != null
  ) "--passphrase-file /run/derived";
  installation_probe = writeShellApplication {
    name = "installation-probe";
    runtimeInputs = [
      bash
      coreutils
      gnugrep
      libfido2
      nix
      util-linux
    ];
    text = ''
      report() {
        ${report_program} "probe: $1"
      }
      error_report() {
        ${report_program} "error: probe: $1"
        exit 1
      }
      trap 'error_report "line $LINENO status $?"' ERR
      report "installer ready"
    ''
    + key_text
    + ''
      store_directory=${storeDir}
      generation="$store_directory/${generation_name}"
      "$generation/cymenixos/bin/cymenixos" install "$generation" \
        --closure "$store_directory/${closure_name}" \
        ${key_arguments} || error_report "install status $?"
      report "installed"
    '';
  };
  installation_invocation = process.invocation (getExe installation_probe) [ ];
in
removeAttrs console_flavor [ "session" ]
// {
  services.programs.installation = {
    adapter = "shell";
    output = "console";
    invocations = [ installation_invocation ];
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
}
