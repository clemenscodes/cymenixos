# Player

The port `flavors.(flavor).applications.media.player`: the programs that play the videos of an account
and open every kind of video they name, a list of adapters side by side: its node selects them by
their names in `adapter`, such as `adapter = [ "mpv" ];`, and retains the settings of each under
`adapters.<name>`, and every adapter it selects is an instance of its own at `adapters.<name>`.

Its setting `default_player` names one of the adapters it selects, or none: the player that another
role opens a video in, such as the manager of files. Every adapter states in the field `default_selection` of
its interface whether it is that one, and where the node selects one adapter alone and names none,
that adapter is the default. A port that needs it reads the port as a map from the name of every
adapter to its interface and takes the default through `module_system.selection`.

Every player reads the theme and the text font of the appearance of its user through the ports
`flavors.(flavor).appearance.theme` and `flavors.(flavor).appearance.fonts.text`, where the flavor
states them, and its setting `appearance` states an exception of the appearance for the players
alone, such as another family of the font, or an `absence` that declines the theme or the font,
which a flavor or the preferences of a user state at the node and never under `adapters`.

A player that retains screenshots, such as `mpv`, reads the directories of the account,
`flavors.(flavor).applications.files.directories`, itself, with a setting of its own for the
directory of a screenshot. Every player reads the region of the account,
`flavors.(flavor).region`, and its setting `languages` states where the preferred languages of the
audio and the subtitles come from: `region`, by default, the language and the fallback languages of
the region where the account has one, or `null`, which leaves the choice of a track to the player.

Its setting `audio` states how a player plays a file with several audio `tracks`: `selection`, one
track at a time, as players do by default, or `mixture`, every track mixed into one, such as a
recording of OBS with a track for every source.
