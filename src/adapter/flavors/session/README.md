# Session

The sessions of a flavor: how a person logs in, and what the person works in once logged in. Three
ports belong to the machine:

- `login`, through which a person logs in, which may also know every session and its seat and
  states the actions of a session;
- `seat`, the manager of the seats where the login manages none, which hands the devices of the
  graphics and of the input to the active session;
- `account_services`, the services every account runs while it has a session.

Three are roles of an account, which the node of a flavor names for every user and
`preferences.(user)` for one user:

- `audio`, the sound server of the person;
- `desktop`, the graphical session of the person, with its `panel`, its `notifications`, its
  `lock` and the `capture` of the screen below it;
- `shell`, the interactive shell of the person, with its `prompt`, its `navigation`, its
  `selection`, its `multiplexer` and its `project_variables` below it.
