# XKB keymap

The keymap of the console for a layout of XKB: `ckbcomp` translates the layout it receives, with
its model, its variant and its options where it receives them, into a keymap that `loadkeys` of
kbd reads. Without them, `ckbcomp` assumes its own model, no variant and no option.
