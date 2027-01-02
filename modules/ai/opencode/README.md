# OpenCode

The skills of OpenCode for a local model. They are a list of their own, since a local model has a smaller context than
Claude Code and reads only the few skills it needs.

- `skills` names the skills of `../superpowers` that the module writes to `~/.config/opencode/skills`. It is empty by
  default. A name that superpowers does not offer fails the evaluation.
- The directory only adds skills. OpenCode also reads its own and those of every other source it knows, so the
  permissions in its settings have to refuse the others. Those settings belong to the machine, which can read `skills`
  for them.
