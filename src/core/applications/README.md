# Applications

The structures that the roles below `flavors.(flavor).applications` share. `application` is the
interface of a role whose program opens files, as a concept: `command`, the command that starts
it, and `media_types`, the media types it opens, none by default. How a desktop of a platform
names the application is a structure of that platform that extends this one.

`roles` takes the dependencies of a port that reads the roles of a person, nested by the key of
every role below `applications`, and yields every role with its `name`, the key joined by dots,
and its `path`. Every role is a port of a list of adapters, such as the browsers, and the port that
reads it receives a map from the name of every selected adapter to its interface.
