use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TableRequest {
    pub description: String,
    pub disk: String,
}

impl Layer for TableRequest {
    type Layer = ApplicationLayer;
}
