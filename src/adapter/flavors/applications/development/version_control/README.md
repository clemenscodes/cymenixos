# Version control

The port `flavors.(flavor).applications.development.version_control`, an `Option`: the systems that
retain the history of the repositories of an account, a list of adapters side by side: its node selects
them by their names in `adapter`, such as `adapter = [ "git" ];`, and retains the settings of each
under `adapters.<name>`, and every system it selects follows the settings of the node. Its setting
`author` states the name and the mail
address that every change of the account records, and none by default, so the system requests them
before the first change. Its setting `signature` states the `key` that signs the changes of the
account, and none by default, and its `subjects`, the kinds that are signed every time, `commit` and
`tag`, none by default, so the key signs only where the account requests it. It depends on every
adapter of `forges` and reads their credentials, so it requests the credentials of every address of
a forge from the program that forge names.

Every other setting leaves its behaviour to the adapter and its program by default, and states it
where an account declares it:

- `branches.default_name`, the name of the first branch of every new repository;
- `pulling.strategy`, how a pull joins the changes of the remote: `merge`, `rebase` or
  `fast_forward`, which refuses every pull that would need a merge;
- `pushing.target`, the branch a push sends without a name: `current_branch`, `upstream_branch`,
  `namesake_upstream_branch`, the upstream branch only where it bears the name of the current
  branch, `matching_branches`, every branch that has a namesake on the remote, or `null`, which
  pushes nothing without a name; `namesake_upstream_branch` by default, as git has it, and `pushing.upstream_automation`, `true` where the first push of a
  branch sets up its upstream, or `false`;
- `text.whitespace.errors`, the problems of whitespace every change reports:
  `trailing_whitespace`, `space_before_tab`, `space_indentation`, `tab_indentation`,
  `line_end_whitespace`, `file_end_blank_lines` and `carriage_return_terminator`, a carriage return
  that ends a line without being an error, and `text.line_ending.conversion`, `recording` where
  line ends turn into those of Unix as a change is recorded, `recording_and_checkout` where they
  turn back into those of Windows in the working tree as well, or `null`, which converts nothing;
- `credentials.store`, whether a store retains the credentials of every remote: `true`, the
  keyring of the flavor, `flavors.(flavor).security.keyring`, retains them, and `false`, no store
  retains them. Left out, the adapter retains them in that keyring where the flavor has one. The
  adapter picks the program of the store itself, so the port names no tool.

Below it, `clients.(client)` are the programs that show and change the repositories, and
`forges.(forge)` the clients of the forges that host them.
