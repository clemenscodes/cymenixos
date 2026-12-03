mod argument;

use std::collections::BTreeMap;

use plan_core_plan::environment_variable::EnvironmentVariable;
use plan_core_plan::environment_variable::parts::EnvironmentVariableParts;
use plan_core_plan::invocation::Invocation;
use plan_core_plan::invocation::parts::InvocationParts;
use serde::Deserialize;

use argument::ArgumentDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct InvocationDocument {
    program: String,
    #[serde(default)]
    arguments: Vec<ArgumentDocument>,
    #[serde(default)]
    environment: BTreeMap<String, String>,
}

impl From<InvocationDocument> for Invocation {
    fn from(document: InvocationDocument) -> Self {
        let InvocationDocument {
            program,
            arguments,
            environment,
        } = document;
        let mut environment_variables = Vec::new();
        for (name, value) in environment {
            let variable_parts = EnvironmentVariableParts { name, value };
            let variable = EnvironmentVariable::from(variable_parts);
            environment_variables.push(variable);
        }
        let parts = InvocationParts {
            program,
            arguments: arguments.into_iter().map(Into::into).collect(),
            environment: environment_variables,
        };
        Self::from(parts)
    }
}
