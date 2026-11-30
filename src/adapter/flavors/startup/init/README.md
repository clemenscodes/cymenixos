# Init

The port `flavors.(flavor).startup.init`: process one of a flavor and the supervision of its
services. It receives the services and the steps of the start of other ports, and its interface
states the `program` the activation hands off to. It depends on the logging of its flavor where
the flavor has one, since every adapter of the init connects each service that states a log to
the recorder of the logging; the init itself logs nothing there, and a flavor without a logging
runs its services without logs.
