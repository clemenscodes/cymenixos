# The cases of Codex

Every case assembles the shared machine of `src/adapter/flavors/tests/fixture` with Codex as the
assistant `daily_assistant` of the flavor and reads what the home of alice receives: the programs
with and without an announcement, the configuration, the instructions and the skill, how the
announcement, a trusted project, the model, the reasoning, the permissions and the instructions
change them, the configuration with only the default approval without any of them, and the defaults and the values
its settings refuse.

No case reads a file that a build produced, so the cases evaluate without building anything. A
case states the text it expects in a file, built from the templates of `foreign_code`, and
compares the path in the store that the adapter names with the path of `writeText` of that text,
which is the same exactly when the text is the same. It then reads the notification and the table
of a trusted project from that text.

The cases of the notifications call the implementation directly, with the interface of a center of
notifications as its dependency or with none, and compare the configuration with the table `tui`
of `foreign_code/interface.toml` where the port serves notifications, and without it where the port
is absent or the setting `notifications` of the assistants declines them.
