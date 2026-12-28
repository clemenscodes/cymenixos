use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::action::Action;
use crate::layer_state::LayerState;
use crate::report::Report;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct SettlementParts {
    pub action: Action,
    pub state: LayerState,
    pub report: Option<Report>,
}

impl Layer for SettlementParts {
    type Layer = DomainLayer;
}

impl ValueObject for SettlementParts {}
