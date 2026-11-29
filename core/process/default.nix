{module_system}: let
  inherit (module_system) structure type;
  argument = structure.closed "argument" {
    variant = structure.field (type.enumeration ["text" "kernel_parameter"]) {};
    text = structure.field (type.option type.text) {default = null;};
    parameter_name = structure.field (type.option type.text) {default = null;};
  };
  invocation = structure.closed "invocation" {
    program = structure.field type.text {};
    arguments = structure.field (type.list argument) {default = [];};
    environment = structure.field (type.map type.text) {default = {};};
  };
  retry = structure.closed "retry" {
    interval_milliseconds = structure.field type.integer {};
    time_bound_milliseconds = structure.field type.integer {};
  };
  step = structure.closed "step" {
    name = structure.field type.text {};
    invocation = structure.field invocation {};
    predecessors = structure.field (type.list type.text) {default = [];};
    retry = structure.field (type.option retry) {default = null;};
  };
  plan = structure.closed "plan" {
    steps = structure.field (type.list step) {default = [];};
    handoff = structure.field (type.option invocation) {default = null;};
    rescue = structure.field (type.option invocation) {default = null;};
  };
  text_argument = text: {
    variant = "text";
    inherit text;
  };
in {
  structures = {inherit argument invocation retry step plan;};
  inherit text_argument;
  kernel_parameter_argument = parameter_name: {
    variant = "kernel_parameter";
    inherit parameter_name;
  };
  invocation = program: arguments: {
    inherit program;
    arguments = map text_argument arguments;
  };
  step = name: invocation_value: declaration:
    {
      inherit name;
      invocation = invocation_value;
    }
    // declaration;
}
