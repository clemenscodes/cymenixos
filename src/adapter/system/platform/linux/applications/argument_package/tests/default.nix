{ platform, packages }:
let
  inherit (builtins) match;
  argument_package = platform.applications.argument_package {
    inherit packages;
  };
  inherit (packages) hello;
  wrapper = argument_package {
    package = hello;
    command = "hello";
    arguments = [
      "--ozone-platform=wayland"
      "--enable-wayland-ime"
    ];
  };
  flag_pattern = ".*--add-flags '--ozone-platform=wayland --enable-wayland-ime'.*";
in
[
  {
    name = "a package without arguments stays as it is";
    outcome =
      argument_package {
        package = hello;
        command = "hello";
        arguments = [ ];
      } == hello;
    expectation = true;
  }
  {
    name = "a package with arguments wraps its program with them";
    outcome = {
      inherit (wrapper) name;
      flags = match flag_pattern wrapper.buildCommand != null;
    };
    expectation = {
      inherit (hello) name;
      flags = true;
    };
  }
]
