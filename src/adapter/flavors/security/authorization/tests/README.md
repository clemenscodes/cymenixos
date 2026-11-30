# The cases of the port authorization

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares them.
The cases check the authorization of a flavor through the check of a configuration, in a tree of
the port `flavors.(flavor)` and the port `flavors.(flavor).security.authorization` alone.
