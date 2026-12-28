_:
let
  inherit (builtins) match;
  compile_pattern = ".*dconf compile \"\\$out\" keyfiles.*";
  database = import ../. {
    dconf = "/dconf";
    stdenvNoCC.mkDerivation = attributes: attributes;
    keyfile = "[org/gnome]\nscheme=dark\n";
  };
in
[
  {
    name = "the database of dconf is named for its kind";
    outcome = database.name;
    expectation = "dconf-database";
  }
  {
    name = "the database of dconf retains the keyfile it compiles";
    outcome = database.keyfile;
    expectation = "[org/gnome]\nscheme=dark\n";
  }
  {
    name = "the keyfile reaches the build as a file";
    outcome = database.passAsFile;
    expectation = [ "keyfile" ];
  }
  {
    name = "the build needs dconf alone";
    outcome = database.nativeBuildInputs;
    expectation = [ "/dconf" ];
  }
  {
    name = "the build compiles the directory of the keyfile into its output";
    outcome = match compile_pattern database.buildCommand != null;
    expectation = true;
  }
]
