# transition_infrastructure_storage_layer_tool_child_process

The adapter of the port `layer_tool` that starts the programs the module system wrote for every
layer, with the arguments the application passes, and lets them use the standard output and the
standard error of the command line. A probe answers with its status: 0 is the presence of the
layer, 4 its absence, 5 a contradiction, 6 an incomplete layer and 7 a layer that needs a
migration. Every other status of a probe, and every status but 0 of any other tool, is an error
with the invocation and the status.
