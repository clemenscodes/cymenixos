use crate::argument::Argument;
use crate::environment_variable::EnvironmentVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InvocationParts {
    pub program: String,
    pub arguments: Vec<Argument>,
    pub environment: Vec<EnvironmentVariable>,
}
