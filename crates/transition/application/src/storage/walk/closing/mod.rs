use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct Closing {
    pub(crate) tool: Tool,
    pub(crate) arguments: Vec<String>,
}

impl Layer for Closing {
    type Layer = ApplicationLayer;
}
