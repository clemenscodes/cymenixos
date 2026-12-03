# The cases of networkmanager

Every case calls the implementation of the adapter with a node that manages some kinds of
devices, with and without a wifi network and a persistent state directory, and compares the
receivers, the services, the group, the files, the steps and the links of its contributions with
their expectation. Further cases read the flags and the inputs of the NetworkManager the adapter
builds: no library of systemd, elogind for the sessions, no cloud setup, paths of the FHS alone,
and the same package in every contribution.
