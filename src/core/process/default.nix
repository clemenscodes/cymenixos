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
  duration = structure "duration" {
    milliseconds = field type.integer { };
  };
  retry = structure "retry" {
    interval = field duration { };
    time_bound = field duration { };
  };
  invocation_structure = structure "invocation" {
    program = field type.text { };
    arguments = list_field argument_structure;
    environment = field (type.map type.text) { default = { }; };
    retry = field (type.option retry) { default = null; };
    necessity = field (type.enumeration [
      "root"
      "none"
    ]) { default = "root"; };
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
    inherit duration retry;
  };
  argument = {
    text = text_argument;
    kernel_parameter = kernel_parameter_argument;
  };
  inherit
    invocation
    seconds_text
    minutes_text
    ;
}
