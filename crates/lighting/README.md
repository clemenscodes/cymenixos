# Lighting

The family of the client of the lighting and the derivation of its program `cymenixos-lighting`,
built from the workspace as a pure package. The program reads a configuration of the lighting, the
servers of the lighting and the look of every device, gives every device of every server its look
of illumination or of darkness, and dims it. It keeps the state of the lighting, which look the
devices show and the brightness, below the state directory of the account that runs it. Its build
runs every test of the workspace through nextest.
