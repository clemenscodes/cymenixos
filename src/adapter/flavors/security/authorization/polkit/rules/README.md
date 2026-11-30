# Rules

The text of the rules of polkit. `text` takes the rule of every grant, the name of its principal,
the identifiers of the actions it allows or none for every action, and its condition, and the
identifiers every rule governs. Every rule allows its actions to the subject of its principal
where the condition is met, with `polkit.Result.AUTH_SELF` where the condition names an
`authentication` and `polkit.Result.YES` where it names none, and the last rule refuses every
governed action to every subject but root. The condition becomes the test of JavaScript through
`condition_composition` of `src/core/permission`, inside parentheses.
