# Environment assembly

The use case `environment_assembly` assembles the configuration of an environment that belongs to
its account, whose authority is that account. It checks the value against the environment of a
composed domain, refuses every grant of a resource the account does not own, and assembles it.
