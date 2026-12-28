use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Confirmation {
    Request,
    Given,
}

impl Layer for Confirmation {
    type Layer = ApplicationLayer;
}
