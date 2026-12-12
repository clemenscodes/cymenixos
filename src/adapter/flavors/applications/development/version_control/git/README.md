# Git

The adapter `git` of the port `flavors.(flavor).applications.development.version_control`: git
with its documentation and git-flow among the programs of the person, from the `packages` of its
settings, `version_control` and `branching`, and its configuration in `.config/git/config`.

The configuration names the `author` of the port as the user of git and states every setting of the
port the person declares: the default branch as `init.defaultBranch`, the strategy of pulling as
`pull.rebase` or `pull.ff`, the target and the upstream of pushing as `push.default` and
`push.autoSetupRemote`, the errors of whitespace as `core.whitespace`, the conversion of line ends
as `core.autocrlf`, and the store of credentials as the helper of every remote, where the port
names none the helper of the keyring of the flavor, `flavors.(flavor).security.keyring`, `libsecret`
for a keyring whose `protocol` is `secret_service`, and none where the port names `none`. A setting the person
leaves out leaves its entry out, so git keeps its own default. Where the port names a `signature`
and the flavor has an agent of keys, its key signs through the program the agent offers, and every
subject of the signature, `commit` and `tag`, is signed every time. Every forge adds the helper of
its addresses, through the invocation the forge offers.

Its setting `comparison` states how git compares and merges: `prompt`, whether the tool of
comparison asks before it starts, and `backup`, whether a merge keeps the backup of a file with a
conflict, each left to git by default. Its `conversions.documents` names the kinds of documents git
compares by their text, none by default: `pdf` adds `*.pdf diff=pdf` to `.config/git/attributes`
and the driver `diff.pdf.textconv`, the program `pdf-text`, `pdf_text.sh`, which prints the text of
a PDF file through `pdftotext` of poppler.

Its dependencies are options of other roles. Where the editors of text name a `default_editor` whose
interface offers a `comparison`, git compares and merges with it as its tool `editor`: the
difference receives the old and the new file, the merge the result, ours, the base and theirs. Where
the flavor states the `accounts` of the mail and a `default_synchronizer` of its synchronizers,
every account is an identity of `git send-email`, sent under its display name and submitted through
the program of the default synchronizer.
