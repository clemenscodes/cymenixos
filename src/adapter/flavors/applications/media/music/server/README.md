# Server

The port `flavors.(flavor).applications.media.music.server`: the server that plays the music
library of a person as a service of the user, so the music goes on while no program controls it.
It requires the directories of the person, the port
`flavors.(flavor).applications.files.directories`, and plays the place `music` among them. Its interface offers what a player needs to reach it: the `library`, its
`directory` relative to the home, the `socket` it listens on, and, where it feeds one, the
`visualizer` with the `pipe` a player reads the samples from.
