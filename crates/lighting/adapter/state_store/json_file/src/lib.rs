mod error;
mod state_document;

use std::env;
use std::fs;
use std::io::ErrorKind;
use std::path::PathBuf;

use lighting_application::port::state_store;
use lighting_core_lighting::lighting_state::LightingState;

pub use error::Error;
use state_document::StateDocument;

const STATE_FILE: &str = "lighting/state.json";
const SUCCESSOR_FILE: &str = "lighting/state.json.next";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct StateStore;

impl From<()> for StateStore {
    fn from((): ()) -> Self {
        Self
    }
}

impl StateStore {
    fn try_state_directory() -> Result<PathBuf, Error> {
        if let Some(directory) = env::var_os("XDG_STATE_HOME") {
            return Ok(PathBuf::from(directory));
        }
        let home = env::var_os("HOME").ok_or(Error::DirectoryAbsence)?;
        Ok(PathBuf::from(home).join(".local/state"))
    }
}

impl state_store::StateStore for StateStore {
    type Error = Error;

    fn try_read_state(&self) -> Result<LightingState, Self::Error> {
        let path = Self::try_state_directory()?.join(STATE_FILE);
        let path_text = path.display().to_string();
        let text = match fs::read_to_string(&path) {
            Ok(text) => text,
            Err(error) if error.kind() == ErrorKind::NotFound => {
                return Ok(LightingState::default());
            }
            Err(error) => {
                return Err(Error::Read {
                    path: path_text,
                    description: error.to_string(),
                });
            }
        };
        let decode_error = |description: String| Error::Decode {
            path: path_text.clone(),
            description,
        };
        let document: StateDocument =
            serde_json::from_str(&text).map_err(|error| decode_error(error.to_string()))?;
        LightingState::try_from(document).map_err(|error| decode_error(error.to_string()))
    }

    fn try_write_state(&self, state: &LightingState) -> Result<(), Self::Error> {
        let directory = Self::try_state_directory()?;
        let path = directory.join(STATE_FILE);
        let successor = directory.join(SUCCESSOR_FILE);
        let path_text = path.display().to_string();
        let write_error = |error: std::io::Error| Error::Write {
            path: path_text.clone(),
            description: error.to_string(),
        };
        let document = StateDocument::from(state);
        let text = serde_json::to_string(&document).map_err(|error| Error::Write {
            path: path_text.clone(),
            description: error.to_string(),
        })?;
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent).map_err(write_error)?;
        }
        fs::write(&successor, text).map_err(write_error)?;
        fs::rename(&successor, &path).map_err(write_error)
    }
}

#[cfg(test)]
mod tests {
    use lighting_core_lighting::appearance::Appearance;
    use lighting_core_lighting::percentage::Percentage;

    use super::*;

    #[test]
    fn a_document_of_the_state_decodes_into_its_appearance_and_brightness()
    -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"appearance": "darkness", "brightness_percent": 40}"#;

        let document: StateDocument = serde_json::from_str(text)?;

        let state = LightingState::try_from(document)?;
        assert_eq!(state.appearance(), Appearance::Darkness);
        assert_eq!(state.brightness(), Percentage::try_from(40)?);
        Ok(())
    }

    #[test]
    fn a_state_encodes_into_its_document() -> Result<(), serde_json::Error> {
        let state = LightingState::default();

        let text = serde_json::to_string(&StateDocument::from(&state))?;

        assert_eq!(
            text,
            r#"{"appearance":"illumination","brightness_percent":100}"#
        );
        Ok(())
    }
}
