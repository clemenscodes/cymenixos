pub mod parts;

use crate::setting_record::SettingRecord;
use parts::ReferenceAdapterParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceAdapter {
    name: String,
    description: Option<String>,
    settings: Vec<SettingRecord>,
    dependencies: Vec<String>,
    receivers: Vec<String>,
}

impl From<ReferenceAdapterParts> for ReferenceAdapter {
    fn from(parts: ReferenceAdapterParts) -> Self {
        let ReferenceAdapterParts {
            name,
            description,
            settings,
            dependencies,
            receivers,
        } = parts;
        Self {
            name,
            description,
            settings,
            dependencies,
            receivers,
        }
    }
}

impl ReferenceAdapter {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn maybe_description(&self) -> Option<&str> {
        self.description.as_deref()
    }

    #[must_use]
    pub fn settings(&self) -> &[SettingRecord] {
        &self.settings
    }

    #[must_use]
    pub fn dependencies(&self) -> &[String] {
        &self.dependencies
    }

    #[must_use]
    pub fn receivers(&self) -> &[String] {
        &self.receivers
    }
}
