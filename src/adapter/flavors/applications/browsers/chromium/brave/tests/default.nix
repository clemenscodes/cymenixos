{ cymenixos }:
let
  inherit (cymenixos) packages;
  inherit (builtins) functionArgs match;
  recipe = import ../.;
  browser = packages.callPackage recipe { };
  bare_browser = browser.override { command_line = ""; };
  flagged_browser = browser.override { command_line = "--incognito"; };
  flag_presence = package: match ".*--add-flags.*" package.preFixup != null;
  arguments = functionArgs recipe;
in
[
  {
    name = "brave is the package of its name at its release";
    outcome = {
      inherit (browser) pname version;
    };
    expectation = {
      pname = "brave";
      version = "1.100.59";
    };
  }
  {
    name = "the command line of brave is an argument with a default";
    outcome = arguments.command_line;
    expectation = true;
  }
  {
    name = "the archive of brave is an argument that has no default";
    outcome = arguments.fetchurl;
    expectation = false;
  }
  {
    name = "brave passes no flag to its wrapper without a command line";
    outcome = flag_presence bare_browser;
    expectation = false;
  }
  {
    name = "brave passes its command line to its wrapper";
    outcome = flag_presence flagged_browser;
    expectation = true;
  }
  {
    name = "brave names the features it turns on and the features it turns off";
    outcome = browser.features;
    expectation = {
      activations = [
        "AcceleratedVideoDecodeLinuxGL"
        "AcceleratedVideoEncoder"
      ];
      deactivations = [
        "OutdatedBuildDetector"
        "UseChromeOSDirectVideoDecoder"
      ];
    };
  }
  {
    name = "brave runs on x86_64 Linux alone, as the program brave";
    outcome = {
      inherit (browser.meta) mainProgram platforms;
    };
    expectation = {
      mainProgram = "brave";
      platforms = [ "x86_64-linux" ];
    };
  }
]
