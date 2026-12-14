# nvd

The adapter `nvd` of the port `GenerationComparison` of the family `transition`: it lists the
difference between the current machine generation and the next one with `nvd diff`, on the
terminal of the account that updates the machine, before the machine changes. It finds `nvd` through
the `PATH` of its caller, and an exit status other than success is an error.
