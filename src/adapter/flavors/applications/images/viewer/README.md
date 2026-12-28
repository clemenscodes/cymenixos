# Viewer

The port `flavors.(flavor).applications.images.viewer`: the programs that show the images of a
account and open every kind of image they name, a list of adapters side by side: its node selects
them by their names in `adapter`, such as `adapter = [ "swayimg" ];`, and retains the settings of each
under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_viewer` names one of the adapters it selects, or none: the viewer that another
role opens an image in, such as the manager of files. Every adapter states in the field `default_selection` of
its interface whether it is that one, and where the node selects one adapter alone and names none,
that adapter is the default. A port that needs it reads the port as a map from the name of every
adapter to its interface and takes the default through `module_system.selection`.

Every viewer reads the style of the key bindings of the keyboard of its user,
`flavors.(flavor).input.keyboard`, where the flavor has one: `vim_style` moves through the viewer
with the keys of vim. Its setting `input` is the exception of the input of `core.input`: a style
it states in `keyboard.bindings.style` wins over the keyboard, its `keyboard.presence` of
`absence` declines the keyboard, and a viewer left without a style retains the keys of the program.

Every viewer reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
and its font of text, `flavors.(flavor).appearance.fonts.text`, where the flavor has them. The
setting `appearance` is the exception of the appearance for the viewers: every field it states replaces that of the flavor for them alone, none is stated by
default, and `appearance.theme = null` declines the theme, so the viewers retain the
look of their programs.
