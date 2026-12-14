# The cases of glibc

Every case calls the implementation of `glibc` with a region and settings filled with their
defaults and reads its interface and the variables of the session it offers in the channel `home`
for its user, and compares the outcome with its expectation.
