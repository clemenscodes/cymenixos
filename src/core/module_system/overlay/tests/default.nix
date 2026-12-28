{ module_system }:
let
  inherit (module_system) overlay;
  package = name: {
    type = "derivation";
    outPath = "/${name}";
  };
  terminal = {
    adapter = "kitty";
    adapters.kitty = {
      socket = "unix:/tmp/kitty";
      shell = ".";
    };
  };
in
[
  {
    name = "a key the value states wins over the base";
    outcome = overlay {
      base = {
        adapter = "kitty";
        shell = "zsh";
      };
      value.adapter = "alacritty";
    };
    expectation = {
      adapter = "alacritty";
      shell = "zsh";
    };
  }
  {
    name = "the overlay descends where both state a set of keys";
    outcome = overlay {
      base = terminal;
      value.adapters.kitty.socket = "unix:/tmp/alice";
    };
    expectation = {
      adapter = "kitty";
      adapters.kitty = {
        socket = "unix:/tmp/alice";
        shell = ".";
      };
    };
  }
  {
    name = "a list of the value replaces the list of the base whole";
    outcome = overlay {
      base.programs = [
        "first"
        "second"
      ];
      value.programs = [ "third" ];
    };
    expectation.programs = [ "third" ];
  }
  {
    name = "a derivation of the value replaces that of the base whole";
    outcome =
      (overlay {
        base.package = package "kitty";
        value.package = package "alacritty";
      }).package.outPath;
    expectation = "/alacritty";
  }
  {
    name = "a set of the value replaces a text of the base whole";
    outcome = overlay {
      base.shell = "zsh";
      value.shell.program = "fish";
    };
    expectation.shell.program = "fish";
  }
  {
    name = "an empty value retains the base";
    outcome = overlay {
      base = terminal;
      value = { };
    };
    expectation = terminal;
  }
]
