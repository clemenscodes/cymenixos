use std::collections::BTreeMap;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct KernelParameters {
    values: BTreeMap<String, String>,
}

impl From<&str> for KernelParameters {
    fn from(command_line: &str) -> Self {
        let mut values = BTreeMap::new();
        for word in command_line.split_whitespace() {
            if let Some((name, value)) = word.split_once('=') {
                let parameter_name = name.to_owned();
                let parameter_value = value.to_owned();
                values.insert(parameter_name, parameter_value);
            }
        }
        Self { values }
    }
}

impl KernelParameters {
    #[must_use]
    pub fn maybe_value(&self, parameter_name: &str) -> Option<&str> {
        self.values.get(parameter_name).map(String::as_str)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_parameter_with_a_value_is_found_by_its_name() {
        let command_line = "console=ttyS0,115200 init=/nix/store/generation/activation quiet";

        let parameters = KernelParameters::from(command_line);

        let value = parameters.maybe_value("init");
        assert_eq!(value, Some("/nix/store/generation/activation"));
    }

    #[test]
    fn a_parameter_without_a_value_has_none() {
        let command_line = "quiet";

        let parameters = KernelParameters::from(command_line);

        let value = parameters.maybe_value("quiet");
        assert_eq!(value, None);
    }
}
