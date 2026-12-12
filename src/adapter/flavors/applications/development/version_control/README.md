# Version control

The port `flavors.(flavor).applications.development.version_control`, an `Option`: the system that
keeps the history of the repositories of a person. Its setting `author` states the name and the mail
address that every change of the person records, and none by default, so the system requests them
before the first change. Its setting `signature` states the `key` that signs the changes of the
person, and none by default, and its `subjects`, the kinds that are signed every time, `commit` and
`tag`, none by default, so the key signs only where the person requests it. It depends on every
adapter of `forges` and reads their credentials, so it requests the credentials of every address of
a forge from the program that forge names.

Every other setting leaves its behaviour to the adapter and its program by default, and states it
where a person declares it:

- `branches.default`, the name of the first branch of every new repository;
- `pulling.strategy`, how a pull joins the changes of the remote: `merge`, `rebase` or
  `fast_forward`, which refuses every pull that would need a merge;
- `pushing.target`, the branch a push sends without a name, `current`, `upstream`, `simple`,
  `matching` or `nothing`, and `pushing.upstream`, `automatic` where the first push of a branch
  sets up its upstream, or `manual`;
- `text.whitespace.errors`, the problems of whitespace every change reports, such as
  `trailing_space` and `space_before_tab`, and `text.line_ending.conversion`, `input` where line
  ends turn into those of Unix as a change is recorded, `input_and_output` where they turn back
  into those of Windows in the working tree as well, or `none`;
- `credentials.store`, the store that keeps the credentials of every remote, `libsecret`, the
  secret service of the session, or `none`, where no store keeps them. Left out, the adapter keeps
  them in the keyring of the flavor, `flavors.(flavor).security.keyring`, where the flavor has
  one.

Below it, `clients.(client)` are the programs that show and change the repositories, and
`forges.(forge)` the clients of the forges that host them.
