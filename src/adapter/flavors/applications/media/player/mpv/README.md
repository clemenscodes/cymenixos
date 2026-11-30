# Mpv

The adapter `mpv` of the port `flavors.(flavor).applications.media.player`: mpv with its script
for MPRIS, so the desktop can control it, started as `mpv` from `mpv.desktop`, the player of MP4,
Matroska, WebM, AVI, QuickTime, MPEG, Ogg, 3GPP, FLV and WMV videos. `foreign_code/input.conf`
seeks 5 seconds with `h` and `l`, a minute with `j` and `k`, and cycles the subtitles with `S`, and
the script `foreign_code/merge-audio-tracks.lua` mixes every audio track of a file with several,
such as a recording of OBS with a track for every source, into one. Both become files below
`.config/mpv` of the home.

mpv reads the theme of the appearance of its user through the port
`flavors.(flavor).appearance.theme`, where the flavor states one, with the exception of the
appearance of its node laid over it by `core.concern.binding`. Where the person has a theme,
`.config/mpv/mpv.conf` is `foreign_code/mpv.conf` filled with its palette, which colors the
background and the display on the screen of mpv; without a theme mpv keeps its own configuration.
