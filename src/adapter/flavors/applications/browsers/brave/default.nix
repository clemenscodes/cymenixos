{ cymenixos, ... }:
let
  inherit (cymenixos) adapter packages ports;
  brave = packages.callPackage ./package { udev = packages.eudev; };
  brave_package =
    package: command_line: package.override { inherit command_line; };
  name = "brave";
  family =
    cymenixos.tree.families."flavors/applications/browsers/chromium_family".declaration
      {
        inherit name;
        distribution = {
          package = brave;
          browser_package = brave_package;
          inherit (brave) features;
          command = "brave";
          desktop_entry = "brave-browser.desktop";
          window_class = "brave-browser";
          directories = {
            configuration = ".config/BraveSoftware/Brave-Browser";
            persistence = [
              ".cache/BraveSoftware"
              ".config/BraveSoftware"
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
