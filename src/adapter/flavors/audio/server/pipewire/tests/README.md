# The cases of pipewire

Every case reads the declaration of the adapter or calls its implementation, and compares its
settings, its interface, its dependency, its channels and the rules and programs it offers in them
with its expectation. The last cases assemble the machine of the cases of the roles,
`src/adapter/flavors/tests/fixture`, with pipewire as the audio of the flavor `console`: with the
realtime priority of rtkit, the authorization of polkit and the bus dbus both reach, it assembles
without errors, and without a realtime priority it is refused with an error at the path of its
audio.
