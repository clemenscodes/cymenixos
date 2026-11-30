use crate::command::variable::CommandVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CommandParts {
    pub program: String,
    pub arguments: Vec<String>,
    pub environment: Vec<CommandVariable>,
}
