pub mod parts;
pub mod variable;

use parts::CommandParts;
use variable::CommandVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Command {
    program: String,
    arguments: Vec<String>,
    environment: Vec<CommandVariable>,
}

impl From<CommandParts> for Command {
    fn from(parts: CommandParts) -> Self {
        let CommandParts {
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

impl Command {
    #[must_use]
    pub fn program(&self) -> &str {
        &self.program
    }

    #[must_use]
    pub fn arguments(&self) -> &[String] {
        &self.arguments
    }

    #[must_use]
    pub fn environment(&self) -> &[CommandVariable] {
        &self.environment
    }
}
