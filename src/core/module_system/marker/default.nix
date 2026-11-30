let
  marker_value = name: {
    module_system_variant = "marker";
    inherit name;
  };
  marker_name = marker: marker.name;
  marker_names = port: map marker_name port.markers;
in
{
  __functor = _: marker_value;
  name = marker_name;
  names = marker_names;
}
