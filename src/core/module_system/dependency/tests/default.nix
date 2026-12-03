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
  place_name = place: place.name;
  place_path = place: place.path;
in
[
  {
    name = "every place of the nested dependencies is named by its path";
    outcome = map place_name (dependency.places declaration);
    expectation = [
      "theme"
      "fonts.monospace"
      "fonts.text"
    ];
  }
  {
    name = "a place keeps the path of its levels";
    outcome = map place_path (dependency.places declaration);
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
    name = "the values of the places nest as the dependencies do";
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
    name = "no dependencies are no places";
    outcome = dependency.places { };
    expectation = [ ];
  }
]
