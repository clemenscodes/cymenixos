use lighting_core_lighting::controller_identity::ControllerIdentity;
use lighting_core_lighting::controller_identity::parts::ControllerIdentityParts;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ControllerDocument {
    name: String,
    serial: Option<String>,
}

impl From<ControllerDocument> for ControllerIdentity {
    fn from(document: ControllerDocument) -> Self {
        let ControllerDocument { name, serial } = document;
        Self::from(ControllerIdentityParts { name, serial })
    }
}
