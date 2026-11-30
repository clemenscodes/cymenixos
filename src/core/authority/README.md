# Authority

Who decides a configuration: the operator of the machine, `machine`, or an account, `account
<name>`. A port states which of the two its places belong to through a marker, `machine_marker`
or `account_marker`. `machine_roots` are the roots of the tree that the machine states, `system`
and `flavors`, and `account_roots` the root whose entries belong to the users, `preferences`. A
port with the marker of an account below `flavors` is a role: its node in a flavor is the value of
the machine for every user, and its node in an entry of `preferences.(user)` the value of that
user. How a platform realizes the authority of the machine, such as root on Linux, is knowledge of
its adapters.
