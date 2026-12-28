_:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    filter
    head
    isString
    match
    split
    storeDir
    ;
  entry_names = entries: concatStringsSep "," (map (entry: entry.name) entries);
  rules =
    sources:
    import ../. {
      eudev.outPath = "/eudev";
      linkFarm = name: entries: {
        outPath = "/farm/${name}/${entry_names entries}";
      };
      stdenvNoCC.mkDerivation = declaration: declaration;
      inherit sources;
    };
  loop_pattern = ".*for directory in ([^;]*); do.*";
  loop_presence = line: isString line && match loop_pattern line != null;
  loop_line = text: head (filter loop_presence (split "\n" text));
  rule_directories =
    sources:
    let
      parts = match loop_pattern (loop_line (rules sources).buildPhase);
    in
    filter isString (split " " (head parts));
  no_sources = {
    files = [ ];
    derivations = [ ];
  };
  stated_sources = {
    files = [
      "/nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-keyboard/70-keyboard.rules"
      "/nix/store/bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb-mouse/80-mouse.rules"
    ];
    derivations = [ "/package" ];
  };
  root_sources = {
    files = [
      "${storeDir}/cccccccccccccccccccccccccccccccc-99-sane.rules"
    ];
    derivations = [ ];
  };
in
[
  {
    name = "the rules of the devices are a derivation named udev-rules";
    outcome = (rules no_sources).name;
    expectation = "udev-rules";
  }
  {
    name = "the rules of the devices unpack nothing and install nothing";
    outcome = {
      inherit (rules no_sources) dontUnpack dontInstall;
    };
    expectation = {
      dontUnpack = true;
      dontInstall = true;
    };
  }
  {
    name = "without offers the rules read the two directories of eudev";
    outcome = rule_directories no_sources;
    expectation = [
      "/eudev/var/lib/udev/rules.d"
      "/eudev/etc/udev/rules.d"
      "/farm/udev-offered-rules/"
    ];
  }
  {
    name = "the rules read each package, then the files that ports offer";
    outcome = rule_directories stated_sources;
    expectation = [
      "/eudev/var/lib/udev/rules.d"
      "/eudev/etc/udev/rules.d"
      "/package/lib/udev/rules.d"
      "/farm/udev-offered-rules/70-keyboard.rules,80-mouse.rules"
    ];
  }
  {
    name = "a rule file that is a root of the store retains its name without the hash";
    outcome = elemAt (rule_directories root_sources) 2;
    expectation = "/farm/udev-offered-rules/99-sane.rules";
  }
]
