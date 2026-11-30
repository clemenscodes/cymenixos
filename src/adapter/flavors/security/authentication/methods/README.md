# Methods

The port `flavors.(flavor).security.authentication.methods.(method)`, an `Option`: the ways to
prove an identity beside the password, such as a hardware key, any number of them, each an entry
with its adapter. A method joins the stack of every service its setting `services` names, or of
every service, if it names none, as a factor that suffices in place of the password, and its
`position`, 0 unless it states another, orders it among the factors, which come before the check
of the password.
