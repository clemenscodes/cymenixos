let
  inherit (builtins)
    attrValues
    filter
    head
    length
    ;
  designated_interface =
    field: interfaces:
    let
      designation_presence = interface: interface.${field} or false;
      selected_interfaces = attrValues interfaces;
      designated_interfaces = filter designation_presence selected_interfaces;
      single_presence = length selected_interfaces == 1;
    in
    if designated_interfaces != [ ] then
      head designated_interfaces
    else if single_presence then
      head selected_interfaces
    else
      null;
  default_interface = designated_interface "default_selection";
in
{
  inherit designated_interface default_interface;
}
