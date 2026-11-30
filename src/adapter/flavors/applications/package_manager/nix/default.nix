{
  core,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (packages) coreutils lib writeText;
  inherit (lib) concatMapStrings;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core) process;
  inclusion_line = file: "!include ${file}\n";
in
adapter {
  port = ports.flavors.applications.package_manager;
  name = "nix";
  dependencies.package_store = type.adapter ports.flavors.package_store;
  receivers = [ ports.preferences ];
  settings = structure "package manager nix" {
    included_files = structure.list_field type.text;
  };
  implementation =
    { settings, entries, ... }:
    let
      inherit (settings) included_files;
      home = account_home entries.user;
      cleanup_arguments = [
        "--recursive"
        "--force"
        "${home}/.nix-defexpr"
        "${home}/.nix-profile"
      ];
      cleanup_step =
        process.program_step "nix_profile_cleanup" "${coreutils}/bin/rm"
          cleanup_arguments
          [ ];
      configuration_text = concatMapStrings inclusion_line included_files;
      configuration = writeText "nix.conf" configuration_text;
    in
    {
      interface = {
        command = "nix";
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution ports.preferences {
          files = [
            {
              path = ".config/nix/nix.conf";
              source = "${configuration}";
            }
            {
              path = ".config/nixpkgs";
              source = "${./foreign_code/nixpkgs}";
            }
          ];
          activation.steps = [ cleanup_step ];
          persistence.directories = [ ".cache/nix" ];
        })
      ];
    };
}
