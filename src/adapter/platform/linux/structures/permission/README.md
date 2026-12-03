# Permission

The permissions on Linux, extending `src/core/permission`. A `realization` states how Linux
realizes some `actions` of a resource by its `resource_name`: through the members of a `group` of
the machine, such as the members of the group `docker`, which reach the socket of docker and so
administer the `container_engine`, through the `messages` of the bus, each a `message` of the
services of the platform, such as the messages of bluez that use the devices of `bluetooth`, or
through an `elevation`, a program that lets the members of a group act as another account, such as
`sudo` for `machine_authority.act`. An elevation states its `mechanism`, the conditions it
enforces, and its `groups`, the group for each condition a grant may state: `passage`, whose
members act at once, `confirmation`, whose members authenticate with the password or a factor,
and `conjunction`, whose members authenticate with the password and a factor. A realization names
exactly one of a group, messages and an elevation: none is an `alternative_absence` and more than
one an `alternative_excess`, at the path of the realization.

`work` is the work of the authorization of the core with these realizations, the reception of the
port `flavors.(flavor).security.authorization`. The adapter of an endpoint or of an elevation
contributes its realizations, and the authorization turns every grant of those actions to an
account into a membership of that group, of the group of its condition, or an access of the
account to those messages.
