# Chromium

The adapter `chromium` of the port `flavors.(flavor).applications.browsers.(browser)`: a browser of
the family of Chromium in the home of its user. Its `distribution` is `chromium`, the default, with
`chromium` of nixpkgs, or `brave`, with the package of its part `brave`; a `package` it states
takes the place of that of its distribution. The browser starts with the `chromium_arguments` of
`platform.applications`: the `arguments` of its `command_line`, none by default, and its
`features`, the `activations` it turns on and the `deactivations` it turns off, none by default,
together with the arguments of the display protocol of the desktop of its user,
`flavors.(flavor).session.desktop`, where the user has one, so on Wayland it runs as a client of
Wayland and never through XWayland. The features of the distribution join them, so Brave also
turns on the decoding and the encoding of video through VA-API and turns off the detector of
outdated builds. Since Chromium keeps only the last of several switches of one kind, every feature
is named in exactly one `--enable-features` and one `--disable-features`, and an argument that
names features itself is an error that points to the features. As the default browser of the
collection, it states the command of its distribution in `BROWSER` in every session of its user.

The distribution decides the directory of its configuration, its command and its desktop entry:
`.config/chromium`, `chromium` and `chromium-browser.desktop` for Chromium, and
`.config/BraveSoftware/Brave-Browser`, `brave` and `brave-browser.desktop` for Brave. Its
configuration and its cache, `.config/chromium` and `.cache/chromium` for Chromium and
`.config/BraveSoftware` and `.cache/BraveSoftware` for Brave, persist on a machine whose root is
erased at every start.

Every extension its settings name gets a file below `External Extensions`, which makes the browser
install it from the Chrome Web Store: by default uBlock Origin, Bitwarden, the Catppuccin icons for
GitHub, Refined GitHub, Eternl, Vimium, the removal of the Shorts of YouTube, the dislikes of
YouTube and the Angular DevTools. The theme of the appearance of its user, with the exception of
the node of the browser laid over it, starts the browser with `--force-dark-mode` where its mode is
`dark_mode`. Every dictionary of its settings is a file below `Dictionaries`; where its settings
state none, the dictionary of the language of the region of its user, such as `de_DE` for the tag
`de-DE`, is the one, where Chromium offers it. Its interface names its command, its desktop entry
and the media types of the web it opens.

The wrapper of `chromium` in nixpkgs prefers a setuid sandbox at `/run/wrappers/bin`, a path of
NixOS that CymenixOS never provides. The adapter overrides that wrapper alone, never Chromium
itself, so it always names the sandbox of its own package and Chromium sandboxes itself through
the namespaces of its user; the text it replaces and the line it writes are the foreign code
`foreign_code/sandbox_probe.sh` and `foreign_code/store_sandbox.sh`. A browser whose wrapper still
names `/run/wrappers` is an error at its `package`.
