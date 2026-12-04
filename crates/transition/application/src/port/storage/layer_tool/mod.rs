use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_declaration::tool::Tool;
use transition_core_storage_layer::finding::Finding;

pub trait LayerTool: DrivenPort {
    type Error: core::error::Error;

    fn try_probe_layer(&self, tool: &Tool, arguments: &[String]) -> Result<Finding, Self::Error>;

    fn try_run_tool(&self, tool: &Tool, arguments: &[String]) -> Result<(), Self::Error>;
}
