pub mod parts;

use std::ffi::OsString;

use parts::CallParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Call {
    arguments: Vec<OsString>,
    variable_names: Vec<OsString>,
}

impl From<CallParts> for Call {
    fn from(parts: CallParts) -> Self {
        let CallParts {
            arguments,
            variable_names,
        } = parts;
        Self {
            arguments,
            variable_names,
        }
    }
}

impl Call {
    #[must_use]
    pub fn arguments(&self) -> &[OsString] {
        &self.arguments
    }

    #[must_use]
    pub fn text_variable_names(&self) -> Vec<String> {
        self.variable_names
            .iter()
            .filter_map(|name| name.to_str())
            .map(str::to_owned)
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::os::unix::ffi::OsStringExt;

    #[test]
    fn a_variable_name_that_is_no_text_is_left_out_of_the_text_names() {
        let call = Call::from(CallParts {
            arguments: Vec::new(),
            variable_names: vec![OsString::from("HOME"), OsString::from_vec(vec![0xff])],
        });

        let names = call.text_variable_names();

        assert_eq!(names, vec!["HOME".to_owned()]);
    }
}
