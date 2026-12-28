# Mpv

The adapter `mpv` of the port `flavors.(flavor).applications.media.player`: mpv, started as `mpv`
from `mpv.desktop`, the player of MP4, Matroska, WebM, AVI, QuickTime, MPEG, Ogg, 3GPP, FLV and WMV
videos. Every setting retains the behaviour of mpv until the account states it:

- `package`, `mpv` of nixpkgs by default, and `scripts`, a list of packages of scripts, such as
  `mpvScripts.mpris`, so the desktop can control it, none by default. Declared scripts reach the
  package through its `override`.
- `bindings`, a map from a key to the command of mpv it runs, such as `h = "seek -5";`, which
  becomes `.config/mpv/input.conf`, none by default.
- `options`, a map from an option of mpv to its value, such as `hwdec = "auto";`, which follows the
  colors in `.config/mpv/mpv.conf`, none by default.

Where the `audio` of the port plays its `tracks` as a `mixture`, the script
`foreign_code/merge-audio-tracks.lua` below `.config/mpv/scripts` mixes every audio track of a
file with several, such as a recording of OBS with a track for every source, into one, and clears
that mix again for a file with one track.

mpv reads the theme of the appearance of its user through the port
`flavors.(flavor).appearance.theme`, where the flavor states one, with the exception of the
appearance of its node laid over it by `core.concern`. Where the account has a theme,
`.config/mpv/mpv.conf` starts with `foreign_code/mpv.conf` filled with its palette, which colors the
background and the display on the screen of mpv.

The lines that follow the colors come from the other ports of the account, each where the account has
it:

- the family of the text font of `flavors.(flavor).appearance.fonts.text`, with the exception of
  the font of its node laid over it, becomes `osd-font` and `sub-font`, the font of the display on
  the screen and of the subtitles. Only the family reaches mpv, since the sizes of mpv are scaled
  pixels and not the points of the font. An exception that is `null` leaves mpv its
  own font.
- the collection `screenshots` of `flavors.(flavor).applications.files.directories`, which mpv
  reads itself, becomes `screenshot-dir` below the home, unless its own setting
  `screenshots.directory` is `working_directory`, the directory mpv was started in, rather than
  `collection`, the default.
- the `tag` of the language of `flavors.(flavor).region`, followed by its fallback languages as
  tags, becomes `alang` and `slang`, the preferred languages of the audio and the subtitles, unless
  the `languages` of the port are `null`.

Without a theme, any of these ports and options, mpv retains its own configuration.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `mpv.desktop`, in the channel `applications`, beside its
command.
