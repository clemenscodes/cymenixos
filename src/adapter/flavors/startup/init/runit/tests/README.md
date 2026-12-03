# The cases of runit

Every case calls the implementation of the adapter with and without a service, with and without
a log of that service, and with and without a logging, and compares the interface, the
dependencies, the receiver, the programs, the files, the directories, the steps of the transition
that prepare every supervision, the steps that publish the services and the errors it yields with
its expectation. Two services whose plans differ never share a supervision. One case reads the `finish` of a service, which delays the
restart of a service that ended with an error by five seconds.
