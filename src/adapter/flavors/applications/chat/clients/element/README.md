# Element

The adapter `element` of the port `flavors.(flavor).applications.chat.clients.(client)`: Element,
the client of Matrix, in the home of its user. It starts with the `chromium_arguments` of
`platform.applications` for the display protocol of the desktop of its user,
`flavors.(flavor).session.desktop`, where the user has one, so on Wayland it runs as a client of
Wayland and never through XWayland. `.config/Element` persists on a machine whose root is erased at
every start. Its interface names `element-desktop`, its desktop entry and the links of Element it
opens.
