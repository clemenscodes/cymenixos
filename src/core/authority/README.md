# Authority

Who decides a configuration: the operator of the machine, `machine`, or an account, `account
<name>`. A port states which of the two its locations belong to through a marker, `machine_marker`
or `account_marker`. `machine_roots` are the roots of the tree that the machine states, `system`
and `flavors`, and `account_roots` the root whose entries belong to the users, `preferences`. A
port with the marker of an account below `flavors` is a role: its node in a flavor is the value of
the machine for every user, and its node in an entry of `preferences.(user)` the value of that
user. How a platform realizes the authority of the machine, such as root on Linux, is knowledge of
its adapters.

`configuration_errors` checks a configuration of an account, the value an account owns and
builds without the authority of the machine: its `authority` is the authority of an account, it
states no key beside `authority` and `preferences`, so it reaches no port of the machine, and its
`preferences` state no entry beside the one of its own account. Every other value is an error at
the key that breaks it, and a value of the wrong shape, such as a configuration or preferences that
are no set of keys or an authority of an account without the name of its account, is a type
mismatch at its location, never a failure of the evaluation.
