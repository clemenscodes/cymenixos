# Input

How the owner types and points in every graphical session, defined once for every program: the
`keyboard`, its model, its layout, the repetition of its keys and the style of its key bindings,
and the `pointer`, its acceleration, the direction it scrolls, its tapping, its hand and its
clicks.

Both ports are roles of a user: the node in a flavor is the input of every user, and an entry of
`preferences.(user)` states what one user prefers, such as
`preferences.alice.input.keyboard.layout = "de"`. The display manager SDDM reads the node in a
flavor, so its greeter types and points as the flavor states.
