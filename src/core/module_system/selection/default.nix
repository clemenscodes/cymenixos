let
  inherit (builtins)
    attrValues
    filter
    head
    length
    ;
  default_presence = interface: interface.default or false;
  default_interface =
    interfaces:
    let
      selected_interfaces = attrValues interfaces;
      default_interfaces = filter default_presence selected_interfaces;
      single_presence = length selected_interfaces == 1;
    in
    if default_interfaces != [ ] then
      head default_interfaces
    else if single_presence then
      head selected_interfaces
    else
      null;
in
{
  inherit default_interface;
}
