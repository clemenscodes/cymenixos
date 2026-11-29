# plan_presentation_command_line

The program `cymenixos-plan`. It receives the path of a plan, composes the adapters of the family
`plan`, follows the plan through the conductor, and ends with the status 0 once a plan without a
handoff is complete; every error reaches the standard error with its reason.
