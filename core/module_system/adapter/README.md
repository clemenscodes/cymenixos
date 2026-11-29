# Adapter

An adapter implements a port. It takes the settings of its port and its own in one structure,
adds its own dependencies to those of its port, names the ports it contributes to as its
`receivers`, and has an `implementation` that yields its interface and its contributions. A call
of an adapter with its settings is a selection, the value a configuration states in a place.
