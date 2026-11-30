use lighting_core_lighting::appearance::Appearance;
use lighting_core_lighting::lighting_state::LightingState;
use serde::Serialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize)]
pub struct StatusDocument {
    appearance: String,
    brightness_percent: u8,
}

impl From<&LightingState> for StatusDocument {
    fn from(state: &LightingState) -> Self {
        let appearance = match state.appearance() {
            Appearance::Illumination => "illumination",
            Appearance::Darkness => "darkness",
        };
        Self {
            appearance: appearance.to_owned(),
            brightness_percent: state.brightness().value(),
        }
    }
}
