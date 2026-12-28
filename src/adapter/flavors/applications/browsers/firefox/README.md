# Firefox

The adapter `firefox` of the port `flavors.(flavor).applications.browsers`: Firefox in the home of
its user, started as `firefox` from `firefox.desktop`, which it states in `BROWSER` in every session
of its user as the default browser of its node, with one profile, `default` below
`.config/mozilla/firefox`, under the `profile_name` its settings state. Its package receives the
policies its settings state and the `native_messaging_hosts` of its settings, none by default, since
the connector of GNOME needs gnome-shell, which needs systemd. Every one of its `language_packs` is
installed from Mozilla for the release of the package; where its settings state none, the pack of
the language of the region of its user, such as `de` for the tag `de-DE`, is the one, and none for
English, which Firefox contains, and `user.js` requests the tag of the region as the language of
Firefox. Its `dictionaries`, derivations of hunspell, are by default the dictionary of the language
of the region, such as `hunspellDicts.de_DE` for the tag `de-DE`, where nixpkgs offers it; `user.js`
names their directory in `spellchecker.dictionary_path` and the tag of the region in
`spellchecker.dictionary`, and an empty list states no dictionary. The region is a concern: the
exception `region` of the node of the browsers is laid over it, so a stated `language.tag` replaces
the language, and a region of `null` declines it, its language, its pack and its
dictionary.

Every default of its settings is the behaviour of Firefox itself, so a machine that states nothing
receives no policy at all. A setting with the value `null` states nothing. A stated value becomes a
policy of the package, and a value that is a preference of Firefox becomes a locked preference of
the policy `Preferences`:

- `privacy`: `telemetry`, `studies` and `form_history`, each on by default and turned off with
  `false`; `recommendations` of extensions and themes; `encryption_requirement`, which makes Firefox
  load every page over HTTPS alone; `crash_reports.submission`, whether reports of crashes leave on
  their own; and `tracking_protection`, its `activation` and the `categories` it adds, out of
  `cryptomining`, `email_tracking`, `fingerprinting` and `suspected_fingerprinting`. Categories
  without a stated `activation` are an error, since the policy of Firefox turns the protection off
  where it states none.
- `services`: `accounts`, `screenshots`, `updates` and `profile_import`, each on by default and
  turned off with `false`.
- `notices`: `first_run`, `post_update` and `default_browser`, the pages and the question Firefox
  shows on its first start, after an update and about the default browser, each on by default;
  `configuration_warning`, the warning of `about:config`; and `translation`, the offer to translate
  a page.
- `passwords`: the `manager` of Firefox; the `primary_password`, which `true` makes an account retain
  and `false` prevents an account from creating; the `saving_offer` for a new login; and the
  `breach_alerts` of the manager.
- `home_page`: the sections of the page of a new tab, its `search`, `highlights` and `weather`, and
  its `top_sites` and `stories`, each with its `activation` and its `sponsorship`.
- `address_bar.suggestions`: the `web` suggestions of Firefox, their `sponsorship`, the
  `online_service` that receives what the owner types, and the suggestions of the `history` and of
  the `top_sites`.
- `startup.page`: the `previous_session`, the `home_page` or a `blank_page`.
- `name_resolution`: its `encryption`, the resolution of names over HTTPS, with its `activation`, its
  `resolver` and its `fallback` to the resolver of the system, the `prefetch` of names, and the
  `prediction` of connections, the policy `NetworkPrediction` with its predictor.
- `tabs.view`: the button and the page of Firefox View.
- `layout`: the `menu_bar` with its `visibility` and its `lock`, which retains it as it is, and the
  `separation` of a `search_bar`, true for a search bar beside the address bar.
- `network`: the `prefetch` of linked pages, the `punycode` of international domain names, and
  `connections`, their `limits` in `total`, per `server` and for an `urgent_start`, and their
  `pacing`.
- `caches`: the `canvas` cache in `items` and its `size` in megabytes, and the `size` of the `font`
  cache in megabytes.
- `accessibility.service`: the service of accessibility, forced on or off.

Every one of its `extensions`, packages of addons such as the ones of NUR, is a link below
`extensions` in the profile, and `user.js` enables every extension found there. Where its settings
state a `search.default_engine` or `search.engines`, the file `search.json.mozlz4` of the profile
contains them: the default engine is the default in private windows too, and every engine is named
by its key, an engine that Firefox brings where it states no `address`, with at most one of its
`aliases`, or an engine of its own with the `address` of the search, its `parameters`, every one of
its `aliases`, its `icon` and its `update_interval`, a duration. An engine whose `visibility` is
`false` is hidden, and its alias still reaches it. More than one alias of an engine that Firefox
brings is an error at `search.engines.(engine).aliases`. The part `search_configuration` compresses
the configuration of the search into the format Firefox reads. Where its settings state
`style.content`, it is `chrome/userContent.css` of the profile, and `user.js` turns on the style
sheets of the profile, which Firefox reads only then.

Where its settings name `bookmarks`, `user.js` makes Firefox import them at every start from
`foreign_code/bookmarks.html`, a file of bookmarks in the format of Netscape: every bookmark is in
the `menu` or in the `toolbar`, below the `folders` it names, and bookmarks that follow each other
in the same folders share them. The mode of the theme of the appearance of its user, with the
exception of the node of the browser laid over it, makes the pages and the toolbar dark or light in
`user.js`. The palette of that theme colours the chrome of Firefox, its toolbars, its tabs, its
address bar and its panels, through `chrome/userChrome.css` of the profile, made from
`foreign_code/userChrome.css`, and `user.js` turns on the style sheets of the profile; a
theme of `null` in the exception declines the mode and the palette. Firefox reads
the fonts `text`, `monospace` and `serif` below `flavors.(flavor).appearance.fonts` itself, each
where the flavor has it, since the port of the browsers reads no font. The `text`
font of the appearance becomes the default font of the pages, a font without serifs, with its family
and its size, the `monospace` font the fixed font, and the `serif` font the font with serifs, each
with the exception of the node laid over it, a size in points turned into the pixels Firefox reads,
and a font of `null` in the exception declines it. `.config/mozilla`, the
directory of its profiles, persists on a machine whose root is erased at every start. Its interface
names its command and the media types of the web it
opens, the `web_media_types` of `platform.applications`.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `firefox.desktop`, and the class of its window, `firefox`, in the channel `applications`, beside its
command.
