# Firefox

The adapter `firefox` of the port `flavors.(flavor).applications.browsers.(browser)`: Firefox in the
home of its user, started as `firefox` from `firefox.desktop`, which it states in `BROWSER` in
every session of its user as the default browser of the collection, with one profile, `default` below
`.config/mozilla/firefox`, under the `profile_name` its settings state. Its package receives the
policies of the adapter, which turn off updates, studies, accounts, telemetry, Pocket, the import
of profiles, the history of forms, the password manager and every suggestion and sponsored site,
lock the protection against tracking, open the previous session, resolve names over HTTPS through
the blocking resolver of Mullvad, force HTTPS and lock the preferences of the cache of the canvas
and of the connections, and the `native_messaging_hosts` of its settings, none by default, since
the connector of GNOME needs gnome-shell, which needs systemd. Every one of its `language_packs` is installed from Mozilla for the release of the
package; where its settings state none, the pack of the language of the region of its user, such as
`de` for the tag `de-DE`, is the one, and none for English, which Firefox contains, and `user.js`
requests the tag of the region as the language of Firefox.

Every one of its `extensions`, packages of addons such as the ones of NUR, is a link below
`extensions` in the profile, and `user.js` enables every extension found there. The file
`search.json.mozlz4` makes DuckDuckGo the default search engine, in private windows too, adds the
search of the packages of Nix at `search.nixos.org` as `nix`, of `mynixos.com` as `mnix` and of the
wiki at `nixos.wiki` as `nw`, and hides the engine Google that Firefox brings, which `@g` still
reaches. `chrome/userContent.css` is `foreign_code/userContent.css`. Where its settings name
`bookmarks`, `user.js` makes Firefox import them at every start from `foreign_code/bookmarks.html`,
a file of bookmarks in the format of Netscape: every bookmark is in the `menu` or in the `toolbar`,
below the `folders` it names, and bookmarks that follow each other in the same folders share them.
The part `search_configuration` compresses the configuration of the search into the format Firefox
reads. The mode of the theme of the appearance of its user, with the exception of the node of the
browser laid over it, makes the pages and the toolbar dark or light in `user.js`.
`.config/mozilla`, the directory of its profiles, persists on a machine whose root is erased at
every start. Its interface names its command, its desktop entry and the media types of
the web it opens.
