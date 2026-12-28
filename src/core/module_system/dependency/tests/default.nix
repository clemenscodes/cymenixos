{ module_system }:
let
  inherit (module_system) dependency type;
  port = {
    key = "flavors.(flavor).appearance.fonts.text";
  };
  declaration = {
    theme = type.adapter port;
    fonts = {
      text = type.option (type.adapter port);
      monospace = type.option (type.adapter port);
    };
  };
  location_name = location: location.name;
  location_path = location: location.path;
in
[
  {
    name = "every location of the nested dependencies is named by its path";
    outcome = map location_name (dependency.locations declaration);
    expectation = [
      "theme"
      "fonts.monospace"
      "fonts.text"
    ];
  }
  {
    name = "a location retains the path of its levels";
    outcome = map location_path (dependency.locations declaration);
    expectation = [
      [ "theme" ]
      [
        "fonts"
        "monospace"
      ]
      [
        "fonts"
        "text"
      ]
    ];
  }
  {
    name = "the values of the locations nest as the dependencies do";
    outcome = dependency.nesting declaration (name: name);
    expectation = {
      theme = "theme";
      fonts = {
        text = "fonts.text";
        monospace = "fonts.monospace";
      };
    };
  }
  {
    name = "no dependencies are no locations";
    outcome = dependency.locations { };
    expectation = [ ];
  }
]
