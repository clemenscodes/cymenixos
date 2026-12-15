use std::collections::BTreeMap;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::enrollment::card::sealing::Sealing;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardParts {
    pub relying_party: String,
    pub salt: String,
    pub fingerprints: BTreeMap<String, String>,
    pub sealing: Option<Sealing>,
}

impl Layer for CardParts {
    type Layer = DomainLayer;
}

impl ValueObject for CardParts {}
