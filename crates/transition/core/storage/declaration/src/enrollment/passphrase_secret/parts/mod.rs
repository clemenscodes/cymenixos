use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PassphraseSecretParts {
    pub source: String,
    pub name: String,
    pub decryption: Tool,
}

impl Layer for PassphraseSecretParts {
    type Layer = DomainLayer;
}

impl ValueObject for PassphraseSecretParts {}
