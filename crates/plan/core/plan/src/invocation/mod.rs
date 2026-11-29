use crate::argument::Argument;
use crate::environment_variable::EnvironmentVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Invocation {
    program: String,
    arguments: Vec<Argument>,
    environment: Vec<EnvironmentVariable>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InvocationParts {
    pub program: String,
    pub arguments: Vec<Argument>,
    pub environment: Vec<EnvironmentVariable>,
}

impl From<InvocationParts> for Invocation {
    fn from(parts: InvocationParts) -> Self {
        let InvocationParts {
            program,
            arguments,
            environment,
        } = parts;
        Self {
            program,
            arguments,
            environment,
        }
    }
}

impl Invocation {
    #[must_use]
    pub fn program(&self) -> &str {
        &self.program
    }

    #[must_use]
    pub fn arguments(&self) -> &[Argument] {
        &self.arguments
    }

    #[must_use]
    pub fn environment(&self) -> &[EnvironmentVariable] {
        &self.environment
    }
}
