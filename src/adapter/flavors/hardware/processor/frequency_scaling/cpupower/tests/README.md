# The cases of cpupower

Every case implements the adapter `cpupower` through the tree of the platform with the governor
`performance` and reads its contribution to the hierarchy: the step `processor_governor` with its
arguments after the activation, and the refusal of a governor outside its enumeration and of a
setting it does not declare.
