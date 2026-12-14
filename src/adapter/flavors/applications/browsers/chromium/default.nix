{ cymenixos, ... }:
let
  inherit (cymenixos) adapter packages ports;
  inherit (builtins) readFile replaceStrings;
  sandbox_probe = readFile ./foreign_code/sandbox_probe.sh;
  store_sandbox = readFile ./foreign_code/store_sandbox.sh;
  sandbox_command =
    wrapper_attributes:
    replaceStrings [ sandbox_probe ] [ store_sandbox ]
      wrapper_attributes.buildCommand;
  sandbox_attributes = wrapper_attributes: {
    buildCommand = sandbox_command wrapper_attributes;
  };
  chromium_package =
    package: command_line:
    let
      command_line_package = package.override {
        commandLineArgs = command_line;
      };
    in
    command_line_package.overrideAttrs sandbox_attributes;
  name = "chromium";
  family =
    cymenixos.tree.families."flavors/applications/browsers/chromium_family".declaration
      {
        inherit name;
        distribution = {
          package = packages.chromium;
          browser_package = chromium_package;
          features = {
            activations = [ ];
            deactivations = [ ];
          };
          command = "chromium";
          desktop_entry = "chromium-browser.desktop";
          window_class = "chromium-browser";
          directories = {
            configuration = ".config/chromium";
            persistence = [
              ".cache/chromium"
              ".config/chromium"
            ];
          };
        };
      };
in
adapter {
  port = ports.flavors.applications.browsers;
  inherit name;
  inherit (family)
    kernel_interfaces
    realizations
    dependencies
    settings
    implementation
    ;
}
