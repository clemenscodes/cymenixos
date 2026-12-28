use domain_driven_design_application::port::DrivenPort;

use crate::storage::declaration::tool::Tool;
use crate::storage::layer::finding::Finding;

pub trait LayerTool: DrivenPort {
    type Error: core::error::Error;

    fn try_probe_layer(&self, tool: &Tool, arguments: &[String]) -> Result<Finding, Self::Error>;

    fn try_run_tool(&self, tool: &Tool, arguments: &[String]) -> Result<(), Self::Error>;
}
