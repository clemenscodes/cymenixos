pub mod parts;

use alloc::vec::Vec;

use crate::session_variable::SessionVariable;
use parts::RestorationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Restoration {
    variables: Vec<SessionVariable>,
}

impl From<RestorationParts> for Restoration {
    fn from(parts: RestorationParts) -> Self {
        let RestorationParts {
            session_variables,
            received_names,
            dropped_names,
        } = parts;
        let variables = session_variables
            .into_iter()
            .filter(|variable| {
                let name = variable.name();
                dropped_names
                    .iter()
                    .any(|dropped_name| dropped_name == name)
                    && !received_names
                        .iter()
                        .any(|received_name| received_name == name)
            })
            .collect();
        Self { variables }
    }
}

impl Restoration {
    #[must_use]
    pub fn variables(&self) -> &[SessionVariable] {
        &self.variables
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;
    use alloc::string::String;
    use alloc::vec;

    use crate::session_variable::parts::SessionVariableParts;

    fn variable_factory(name: &str, value: &str) -> SessionVariable {
        SessionVariable::from(SessionVariableParts {
            name: name.to_owned(),
            value: value.to_owned(),
        })
    }

    fn names_factory(names: &[&str]) -> Vec<String> {
        names.iter().map(|name| (*name).to_owned()).collect()
    }

    #[test]
    fn a_session_variable_the_loader_dropped_is_restored() {
        let parts = RestorationParts {
            session_variables: vec![
                variable_factory("LD_LIBRARY_PATH", "/usr/lib/jack"),
                variable_factory("XDG_DATA_DIRS", "/usr/share"),
            ],
            received_names: names_factory(&["XDG_DATA_DIRS", "HOME"]),
            dropped_names: vec!["LD_LIBRARY_PATH".to_owned(), "TMPDIR".to_owned()],
        };

        let restoration = Restoration::from(parts);

        let expectation = vec![variable_factory("LD_LIBRARY_PATH", "/usr/lib/jack")];
        assert_eq!(restoration.variables(), expectation.as_slice());
    }

    #[test]
    fn a_variable_the_call_still_has_retains_the_value_of_the_call() {
        let parts = RestorationParts {
            session_variables: vec![variable_factory("TMPDIR", "/tmp")],
            received_names: names_factory(&["TMPDIR"]),
            dropped_names: vec!["TMPDIR".to_owned()],
        };

        let restoration = Restoration::from(parts);

        assert_eq!(restoration.variables(), &[]);
    }

    #[test]
    fn a_session_variable_the_loader_retains_is_never_restored() {
        let parts = RestorationParts {
            session_variables: vec![variable_factory("XDG_DATA_DIRS", "/usr/share")],
            received_names: names_factory(&["HOME"]),
            dropped_names: vec!["LD_LIBRARY_PATH".to_owned()],
        };

        let restoration = Restoration::from(parts);

        assert_eq!(restoration.variables(), &[]);
    }
}
