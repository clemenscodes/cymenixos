use lighting_core_lighting::appearance::Appearance;
use serde::Deserialize;
use serde::Serialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AppearanceDocument {
    Illumination,
    Darkness,
}

impl From<AppearanceDocument> for Appearance {
    fn from(document: AppearanceDocument) -> Self {
        match document {
            AppearanceDocument::Illumination => Self::Illumination,
            AppearanceDocument::Darkness => Self::Darkness,
        }
    }
}

impl From<Appearance> for AppearanceDocument {
    fn from(appearance: Appearance) -> Self {
        match appearance {
            Appearance::Illumination => Self::Illumination,
            Appearance::Darkness => Self::Darkness,
        }
    }
}
