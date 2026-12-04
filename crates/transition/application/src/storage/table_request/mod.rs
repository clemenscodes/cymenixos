use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TableRequest {
    pub description: String,
    pub disk: String,
}

impl Layer for TableRequest {
    type Layer = ApplicationLayer;
}
