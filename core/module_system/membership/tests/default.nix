{module_system}: let
  inherit (module_system) adapter cost membership port structure type;
  editor_port = port {
    name = "environment.text_editor";
    adapter_cost = cost.activation;
  };
  zed = adapter {
    port = editor_port;
    name = "zed";
    implementation = _: {};
  };
  neovim = adapter {
    port = editor_port;
    name = "neovim";
    implementation = _: {};
  };
  environment =
    structure.specification (structure.closed "environment" {
      text_editors = structure.field (type.list (type.adapter editor_port)) {default = [];};
      default_text_editor = structure.field (type.option (type.adapter editor_port)) {default = null;};
    }) (membership {
      name = "default text editor";
      member = "default_text_editor";
      collection = "text_editors";
    });
  errors = value:
    type.specification_errors {
      type = environment;
      inherit value;
    };
in [
  {
    name = "a structure keeps the specifications it receives";
    outcome = map (specification: specification.name) environment.specifications;
    expectation = ["default text editor"];
  }
  {
    name = "a default among the collection conforms to the membership";
    outcome = errors {
      text_editors = [(zed {}) (neovim {})];
      default_text_editor = neovim {};
    };
    expectation = [];
  }
  {
    name = "no default conforms to the membership";
    outcome = errors {text_editors = [(zed {})];};
    expectation = [];
  }
  {
    name = "a default outside the collection is a membership absence";
    outcome = errors {
      text_editors = [(zed {})];
      default_text_editor = neovim {};
    };
    expectation = [
      {
        variant = "membership_absence";
        path = ["default_text_editor"];
        collection_name = "text_editors";
      }
    ];
  }
  {
    name = "a port states its markers, and none by default";
    outcome = {
      bare =
        (port {
          name = "bare";
          adapter_cost = cost.activation;
        }).markers;
      marked =
        map (marker: marker.name)
        (port {
          name = "marked";
          adapter_cost = cost.activation;
          markers = [(module_system.marker "authority.machine")];
        }).markers;
    };
    expectation = {
      bare = [];
      marked = ["authority.machine"];
    };
  }
]
