use plan_core_plan::environment_variable::EnvironmentVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CommandVariable {
    name: String,
    value: String,
}

impl From<&EnvironmentVariable> for CommandVariable {
    fn from(variable: &EnvironmentVariable) -> Self {
        let name = variable.name().to_owned();
        let value = variable.value().to_owned();
        Self { name, value }
    }
}

impl CommandVariable {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn value(&self) -> &str {
        &self.value
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use plan_core_plan::environment_variable::parts::EnvironmentVariableParts;

    #[test]
    fn a_command_variable_keeps_the_name_and_the_value_of_its_environment_variable() {
        let parts = EnvironmentVariableParts {
            name: "LANG".to_owned(),
            value: "C.UTF-8".to_owned(),
        };
        let environment_variable = EnvironmentVariable::from(parts);

        let variable = CommandVariable::from(&environment_variable);

        assert_eq!(variable.name(), "LANG");
        assert_eq!(variable.value(), "C.UTF-8");
    }
}
