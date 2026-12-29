# The cases of the pinentry of the cards

Every case reads the text of the program `card-pinentry` and checks that it stops a request of a
race that already ended in silence and names only a request that still runs and refuses its stop,
that it asks every agent at once with a fresh cache, that a request its client marks as one of the
race through `PINENTRY_USER_DATA` asks its own machine alone, that it answers `GETINFO pid` with its own
process, that a confirmation counts as given
despite `Unknown option`, that a window whose time ran out is asked again and is not
reported as a missing answer, that a window or a confirmation reaches every
agent as `GET_CONFIRMATION` and stays on its own machine as the pinentry of an agent, and that the
error of a wrong PIN reaches every agent and the pinentry of this machine.
