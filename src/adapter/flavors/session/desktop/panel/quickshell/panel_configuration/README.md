# Panel configuration

The part `panel_configuration` of the adapter `quickshell`: the directory of QML of the
configuration `cymenix`, its `source`, with its `Theme.qml` replaced by the `theme_file` it
receives, the theme the adapter fills with the colors and the font of the appearance of the
account, and its `Settings.qml` replaced by the `settings_file` it receives, which states the
settings of the panel and of the adapter that the QML reads. Two singletons the source names in its
`qmldir` and does not contain join it: `Commands.qml`, the `commands_file`, with the commands of
the actions of the login, and `Widgets.qml`, the `widgets_file`, with the widgets of the hardware
the machine has.
