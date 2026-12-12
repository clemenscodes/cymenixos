{ module_system }:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  argument_structure = structure "argument" {
    variant = field (type.enumeration [
      "text"
      "kernel_parameter"
    ]) { };
    text = field (type.option type.text) { default = null; };
    parameter_name = field (type.option type.text) { default = null; };
  };
  invocation_structure = structure "invocation" {
    program = field type.text { };
    arguments = list_field argument_structure;
    environment = field (type.map type.text) { default = { }; };
  };
  duration = structure "duration" {
    milliseconds = field type.integer { };
  };
  retry = structure "retry" {
    interval = field duration { };
    time_bound = field duration { };
  };
  step_structure = structure "step" {
    name = field type.text { };
    invocation = field invocation_structure { };
    predecessors = list_field type.text;
    retry = field (type.option retry) { default = null; };
  };
  plan = structure "plan" {
    steps = list_field step_structure;
    handoff = field (type.option invocation_structure) { default = null; };
    rescue = field (type.option invocation_structure) { default = null; };
  };
  text_argument = text: {
    variant = "text";
    inherit text;
  };
  kernel_parameter_argument = parameter_name: {
    variant = "kernel_parameter";
    inherit parameter_name;
  };
  invocation = program: arguments: {
    inherit program;
    arguments = map text_argument arguments;
  };
  step =
    name: invocation_value: declaration:
    {
      inherit name;
      invocation = invocation_value;
    }
    // declaration;
  program_step =
    name: program: arguments: predecessors:
    step name (invocation program arguments) { inherit predecessors; };
  marker_step =
    program: name: predecessors:
    program_step name program [ ] predecessors;
  fraction_text =
    remainder: unit:
    let
      scale = 1000000;
      digits = builtins.substring 1 6 (toString (scale + remainder * scale / unit));
      significant = builtins.match "(.*[^0])0*" digits;
    in
    builtins.head significant;
  quotient_text =
    milliseconds: unit:
    let
      whole = milliseconds / unit;
      remainder = milliseconds - whole * unit;
    in
    if remainder == 0 then
      toString whole
    else
      "${toString whole}.${fraction_text remainder unit}";
  seconds_text = duration: quotient_text duration.milliseconds 1000;
  minutes_text = duration: quotient_text duration.milliseconds 60000;
in
{
  structures = {
    argument = argument_structure;
    invocation = invocation_structure;
    step = step_structure;
    inherit duration retry plan;
  };
  argument = {
    text = text_argument;
    kernel_parameter = kernel_parameter_argument;
  };
  inherit
    invocation
    step
    program_step
    marker_step
    seconds_text
    minutes_text
    ;
}
