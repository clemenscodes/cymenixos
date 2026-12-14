# Chromium

The adapter `chromium` of the port `flavors.(flavor).applications.browsers`: Chromium of nixpkgs in
the home of its user, started as `chromium` from `chromium-browser.desktop`. Everything it shares
with the other browsers of the family of Chromium, its settings, its command line, its extensions,
its dictionaries, `BROWSER` and its interface, is the `declaration` of the family
`chromium_family` beside it, which it calls with its name and its distribution: `chromium` of nixpkgs,
no features of its own, its configuration at `.config/chromium`, and `.config/chromium` and
`.cache/chromium`, which persist on a machine whose root is erased at every start.

The wrapper of `chromium` in nixpkgs prefers a setuid sandbox at `/run/wrappers/bin`, a path of
NixOS that CymenixOS never provides. The adapter overrides that wrapper alone, never Chromium
itself, so it always names the sandbox of its own package and Chromium sandboxes itself through
the namespaces of its user; the text it replaces and the line it writes are the foreign code
`foreign_code/sandbox_probe.sh` and `foreign_code/store_sandbox.sh`. A browser whose wrapper still
names `/run/wrappers` is an error at `adapters.chromium.package`.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
