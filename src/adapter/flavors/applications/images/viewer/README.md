# Viewer

The port `flavors.(flavor).applications.images.viewer`: the programs that show the images of a
person and open every kind of image they name, a list of adapters side by side: its node selects
them by their names in `adapter`, such as `adapter = [ "swayimg" ];`, and keeps the settings of each
under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_viewer` names one of the adapters it selects, or none: the viewer that another
role opens an image in, such as the manager of files. Every adapter states in the field `default` of
its interface whether it is that one, and where the node selects one adapter alone and names none,
that adapter is the default. A port that needs it reads the port as a map from the name of every
adapter to its interface and takes the default through `module_system.selection`.
