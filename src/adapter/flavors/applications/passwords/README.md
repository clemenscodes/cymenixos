# Passwords

The port `flavors.(flavor).applications.passwords`, an `Option`: the managers that retain the
passwords of an account in a vault, fill them in where the account logs in and generate new ones, a
list of adapters side by side: its node selects them by their names in `adapter`, such as `adapter =
[ "bitwarden" ];`, and retains the settings of each under `adapters.<name>`, and every adapter it
selects is an instance of its own at `adapters.<name>`.
