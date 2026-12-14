# Security

The security on Linux, extending `src/core/security`. A stack of authentication on Linux loads a
module for every factor and every participant, and the module belongs to the tool of the adapter
that offers it, never to the stack. Every stack loads its modules through one interface, which
the adapter of the port `flavors.(flavor).security.authentication.stack` knows, such as `pam` for
`linux_pam`, and a provider renders its module for every interface its tool offers. So
`authentication.factor` and `authentication.participant` add `modules`, a map from the name of an
interface to an `authentication.module`: the `path` of the module, such as `pam_u2f.so` of the
package of the adapter of the method `u2f`, and the `arguments` the provider renders from its
own settings. The stack takes the module of its own interface and refuses a factor or a participant
that offers none.

`authentication.work` is the work of the stack of the core with these factors and participants,
the structure of the channel `authentication`, which the adapter of the port
`flavors.(flavor).security.authentication.stack` reads.
