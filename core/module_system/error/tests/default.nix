{module_system}: let
  inherit (module_system) error;
in [
  {
    name = "a type mismatch describes its path with the index of a list";
    outcome = error.description (error.type_mismatch {
      path = ["text_editors" 2 "theme"];
      expectation = "a text";
      finding = "an integer";
    });
    expectation = "text_editors[2].theme: expected a text, found an integer";
  }
  {
    name = "an error at the root describes the configuration";
    outcome = error.description (error.type_mismatch {
      path = [];
      expectation = "a structure machine";
      finding = "a list";
    });
    expectation = "the configuration: expected a structure machine, found a list";
  }
  {
    name = "a cycle describes its paths in their order";
    outcome = error.description (error.cycle {paths = [["alpha"] ["beta"]];});
    expectation = "the adapters at alpha -> beta depend on each other in a cycle";
  }
]
