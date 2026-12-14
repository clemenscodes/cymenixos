use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::enrollment::card::Card;
use crate::enrollment::passphrase_secret::PassphraseSecret;
use crate::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnrollmentParts {
    pub cards: Vec<Card>,
    pub passphrase: Option<PassphraseSecret>,
    pub firmware_source: Option<String>,
    pub addition: Tool,
}

impl Layer for EnrollmentParts {
    type Layer = DomainLayer;
}

impl ValueObject for EnrollmentParts {}
