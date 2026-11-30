# Stack

The port `flavors.(flavor).security.authentication.stack`, required wherever the authentication
of a flavor is stated: the stack that authenticates a person for every service of a flavor, such
as `login`. It receives the services, the factors and the participants other ports need, as
`authentication.work` of `src/core/security` states them, each factor and each participant by
its kind and the settings of its kind, and its adapter chooses what realizes each kind.
