# Office

The port `flavors.(flavor).applications.documents.office`, a role of an account and an `Option`: the
programs that write and edit documents, spreadsheets and presentations, a list of adapters side by
side: its node selects them by their names in `adapter`, such as `adapter = [ "libreoffice" ];`, and
retains the settings of each under `adapters.<name>`, and every adapter it selects is an instance of
its own at `adapters.<name>`.

Its setting `default_office_suite` names one of the adapters it selects, or none: the program that
opens a media type that several of them claim. Every adapter states in the field `default_selection` of its
interface whether it is that one, and where the node selects one adapter alone and names none, that
adapter is the default. A port that needs it reads the port as a map from the name of every adapter
to its interface and takes the default through `module_system.selection`.

The interface of every adapter is a tool: the `application` of `core.applications`, with the
`command` that starts it and the `media_types` of the documents it opens, and whether it is the
default. An adapter for Linux offers its desktop entry in the channel `applications`, beside its
command.
