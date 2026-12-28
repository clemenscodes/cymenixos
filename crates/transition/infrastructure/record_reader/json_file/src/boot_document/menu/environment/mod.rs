use serde::Deserialize;
use transition_application::boot::record::menu::environment::Environment;
use transition_application::boot::record::menu::environment::parts::EnvironmentParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EnvironmentDocument {
    path: String,
    template: String,
    size: usize,
    filler: String,
}

impl From<EnvironmentDocument> for Environment {
    fn from(document: EnvironmentDocument) -> Self {
        let EnvironmentDocument {
            path,
            template,
            size,
            filler,
        } = document;
        let parts = EnvironmentParts {
            path,
            template,
            size,
            filler,
        };
        Self::from(parts)
    }
}
