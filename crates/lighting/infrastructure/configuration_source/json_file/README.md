# lighting_infrastructure_configuration_source_json_file

The adapter of the port `configuration_source` that reads the configuration of the lighting from
a file of JSON: its `servers`, each a `host` and a `port`, and its `devices`, each its
`controller`, its `looks` and its `zones`, in the form of the port
`flavors.(flavor).hardware.peripherals.lighting`.
