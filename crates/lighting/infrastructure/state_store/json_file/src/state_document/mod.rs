pub mod appearance_document;

use lighting_application::appearance::Appearance;
use lighting_application::lighting_state::LightingState;
use lighting_application::lighting_state::parts::LightingStateParts;
use lighting_application::percentage::Percentage;
use lighting_application::value_error::ValueError;
use serde::Deserialize;
use serde::Serialize;

use appearance_document::AppearanceDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct StateDocument {
    appearance: AppearanceDocument,
    brightness_percent: i64,
}

impl TryFrom<StateDocument> for LightingState {
    type Error = ValueError;

    fn try_from(document: StateDocument) -> Result<Self, Self::Error> {
        let StateDocument {
            appearance,
            brightness_percent,
        } = document;
        let parts = LightingStateParts {
            appearance: Appearance::from(appearance),
            brightness: Percentage::try_from(brightness_percent)?,
        };
        Ok(Self::from(parts))
    }
}

impl From<&LightingState> for StateDocument {
    fn from(state: &LightingState) -> Self {
        Self {
            appearance: AppearanceDocument::from(state.appearance()),
            brightness_percent: i64::from(state.brightness().value()),
        }
    }
}
