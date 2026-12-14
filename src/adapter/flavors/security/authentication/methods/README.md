# Methods

The port `flavors.(flavor).security.authentication.methods.(method)`, an `Option`: the ways to
prove an identity beside the password, such as a hardware key, any number of them, each an entry
with its adapter. A method joins the stack of every service whose purpose its setting `purposes`
names, such as `console_login`, `display_login`, `remote_login`, `screen_unlock`, `elevation`,
`confirmation` or `account_change`, or of every service, if it names none, as a factor that
suffices in place of the password. The factors come before the check of the password, in the
order of their entries.
