# Server

The port `flavors.(flavor).applications.media.music.server`: the servers that play the music library
of a person as a service of the user, so the music goes on while no program controls it, a list of
adapters side by side: its node selects them by their names in `adapter`, such as `adapter = [ "mpd"
];`, and keeps the settings of each under `adapters.<name>`, and every adapter it selects is an
instance of its own at `adapters.<name>`.

Its setting `default_server` names one of the adapters it selects, or none: the server that every
player of music controls. Every adapter states in the field `default` of its interface whether it is
that one, and where the node selects one adapter alone and names none, that adapter is the default.
A port that needs it reads the port as a map from the name of every adapter to its interface and
takes the default through `module_system.selection`.

Every server requires the directories of the person, the port
`flavors.(flavor).applications.files.directories`, and plays the place `music` among them. It reads
the audio server of the machine, `flavors.(flavor).audio.server`, whose protocols name the output
it plays through, and the discovery of the machine, `flavors.(flavor).network.names.discovery`,
through which it announces itself, each where the flavor has it. Its
interface offers what a player needs to reach it: the `library`, its `directory` relative to the
home, the `socket` it listens on, where it feeds one the `visualizer` with the `pipe` a player reads
the samples from, and whether it is the default.
