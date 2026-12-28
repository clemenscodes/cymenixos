# Forges

The port `flavors.(flavor).applications.development.version_control.forges`, an `Option`: the
clients of the forges that host repositories of an account, such as their reviews and their issues, a
list of adapters side by side: its node selects them by their names in `adapter`, such as `adapter =
[ "gh" ];`, and retains the settings of each under `adapters.<name>`, and every adapter it selects is
an instance of its own at `adapters.<name>`. Every forge offers its `credentials` in its interface:
for every address of the forge, the invocation of the program that hands the credentials of that
address to the version control, which writes them into its configuration. A forge reads the theme of
the appearance of its user, `flavors.(flavor).appearance.theme`, where the flavor has one.

The setting `protocol`, `ssh` or `https`, is the protocol through which every forge clones and
pushes the repositories of the account, left to the client of the forge by default.

The setting `appearance` is the exception of the appearance for the forges: every field of the
theme, the cursor and the fonts it states replaces that of the flavor for them alone, and none is
stated by default.
