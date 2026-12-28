{ packages, ... }:
let
  inherit (builtins) match;
  driver = derivation {
    name = "driver-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  layout = packages.callPackage ../. { drivers = [ driver ]; };
  install_text = layout.drvAttrs.installPhase;
in
[
  {
    name = "the layout of drivers of 32 bits is one package of the programs of the root";
    outcome = layout.name;
    expectation = "i686-drivers";
  }
  {
    name = "the layout links the libraries of every driver below lib32";
    outcome =
      match ''.*lndir -silent "\$driver_path/lib" "\$out/lib32".*'' install_text
      != null;
    expectation = true;
  }
  {
    name = "the layout renames every vendor file with i686 before its extension";
    outcome = match ''.*vendor_name="\$vendor_name\.i686".*'' install_text != null;
    expectation = true;
  }
  {
    name = "a vendor file whose name already names i686 retains its name";
    outcome =
      match ''.*if \[\[ "\$vendor_name" != \*i686\* ]].*'' install_text != null;
    expectation = true;
  }
  {
    name = "the layout names every driver it receives";
    outcome = match ".*-driver-1[.]0.*" install_text != null;
    expectation = true;
  }
]
