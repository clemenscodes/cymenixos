# The cases of the patched packages

The cases show that the flags of the patched packages name no path of NixOS, that the loader of
the generation keeps the cache of the libraries, and that discord runs without the environment of
bubblewrap and names the drivers of Vulkan of the hierarchy in place of the path of NixOS. They
also show that elogind keeps the state of the sessions below `/run/elogind`, that polkit,
`linux-pam`, `seatd` and `wireplumber` link that elogind and are built for it, that `weston` and
the backend of `hyprland` open their devices through that `seatd`, and that NetworkManager looks
for the seats below `/run/elogind`.
