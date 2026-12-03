mod error;

use std::fs;
use std::path::PathBuf;

use wrapper_application::port::session_source;
use wrapper_core_handoff::session_variable::SessionVariable;
use wrapper_core_handoff::session_variable::parts::SessionVariableParts;

pub use error::Error;
use error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SessionSource {
    path: PathBuf,
}

impl From<()> for SessionSource {
    fn from((): ()) -> Self {
        let path = PathBuf::from("/etc/environment");
        Self { path }
    }
}

impl From<PathBuf> for SessionSource {
    fn from(path: PathBuf) -> Self {
        Self { path }
    }
}

fn is_name(text: &str) -> bool {
    !text.is_empty()
        && text
            .chars()
            .all(|character| character.is_ascii_alphanumeric() || character == '_')
}

impl SessionSource {
    fn line_error(&self, line_position: usize, line: &str) -> Error {
        Error::from(ErrorParts {
            path: self.path.display().to_string(),
            description: format!("line {line_position}: not NAME=value: {line}"),
        })
    }

    fn try_parse_variables(&self, text: &str) -> Result<Vec<SessionVariable>, Error> {
        let mut variables = Vec::new();
        for (line_index, line) in text.lines().enumerate() {
            let line_position = line_index + 1;
            let trimmed_line = line.trim_start();
            if trimmed_line.is_empty() || trimmed_line.starts_with('#') {
                continue;
            }
            let separator_position = line
                .find('=')
                .ok_or_else(|| self.line_error(line_position, line))?;
            let name = line
                .get(..separator_position)
                .ok_or_else(|| self.line_error(line_position, line))?;
            let value = line
                .get(separator_position + 1..)
                .ok_or_else(|| self.line_error(line_position, line))?;
            if !is_name(name) {
                return Err(self.line_error(line_position, line));
            }
            variables.push(SessionVariable::from(SessionVariableParts {
                name: name.to_owned(),
                value: value.to_owned(),
            }));
        }
        Ok(variables)
    }
}

impl session_source::SessionSource for SessionSource {
    type Error = Error;

    fn try_read_session_variables(&self) -> Result<Vec<SessionVariable>, Self::Error> {
        let text = fs::read_to_string(&self.path).map_err(|source| {
            Error::from(ErrorParts {
                path: self.path.display().to_string(),
                description: source.to_string(),
            })
        })?;
        self.try_parse_variables(&text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use session_source::SessionSource as _;

    fn try_create_source(name: &str, text: &str) -> Result<SessionSource, Error> {
        let process_identifier = std::process::id();
        let file_name = format!("cymenixos_session_source_{process_identifier}_{name}");
        let temporary_directory = std::env::temp_dir();
        let path = temporary_directory.join(file_name);
        let source = SessionSource::from(path);
        fs::write(&source.path, text).map_err(|error| {
            Error::from(ErrorParts {
                path: source.path.display().to_string(),
                description: error.to_string(),
            })
        })?;
        Ok(source)
    }

    fn variable_factory(name: &str, value: &str) -> SessionVariable {
        SessionVariable::from(SessionVariableParts {
            name: name.to_owned(),
            value: value.to_owned(),
        })
    }

    #[test]
    fn every_line_of_a_name_and_a_value_is_a_session_variable() -> Result<(), Error> {
        let source = try_create_source(
            "variables",
            "LD_LIBRARY_PATH=/usr/lib/jack:/usr/lib/sane\n\n# a remark of root\nXDG_DATA_DIRS=/usr/share\nEMPTY=\n",
        )?;

        let variables = source.try_read_session_variables();

        let expectation = vec![
            variable_factory("LD_LIBRARY_PATH", "/usr/lib/jack:/usr/lib/sane"),
            variable_factory("XDG_DATA_DIRS", "/usr/share"),
            variable_factory("EMPTY", ""),
        ];
        assert_eq!(variables, Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_line_without_a_name_and_a_value_is_an_error_with_its_position() -> Result<(), Error> {
        let source = try_create_source(
            "malformed",
            "TMPDIR=/tmp\nexport TZDIR=/usr/share/zoneinfo\n",
        )?;

        let variables = source.try_read_session_variables();

        let description = variables.map_err(|error| error.description().to_owned());
        assert_eq!(
            description,
            Err("line 2: not NAME=value: export TZDIR=/usr/share/zoneinfo".to_owned())
        );
        Ok(())
    }

    #[test]
    fn an_absent_file_is_an_error_with_its_path() {
        let path = std::env::temp_dir().join(format!(
            "cymenixos_session_source_{}_absent",
            std::process::id()
        ));
        let source = SessionSource::from(path.clone());

        let variables = source.try_read_session_variables();

        let error_path = variables.map_err(|error| error.path().to_owned());
        assert_eq!(error_path, Err(path.display().to_string()));
    }
}
