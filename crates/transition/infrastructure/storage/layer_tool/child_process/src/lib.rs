mod error;
mod probe_status;

use std::process::Command;
use std::process::ExitStatus;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::layer_tool;
use transition_application::storage::declaration::tool::Tool;
use transition_application::storage::layer::finding::Finding;

pub use error::Error;
use probe_status::ProbeStatus;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct LayerTool;

impl From<()> for LayerTool {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for LayerTool {
    type Layer = InfrastructureLayer;
}

impl Adapter for LayerTool {}

impl Port for LayerTool {}

impl DrivenPort for LayerTool {}

fn invocation_text(tool: &Tool, arguments: &[String]) -> String {
    let mut words = vec![tool.text()];
    words.extend(arguments.iter().map(String::as_str));
    words.join(" ")
}

fn try_start_tool(tool: &Tool, arguments: &[String]) -> Result<ExitStatus, Error> {
    Command::new(tool.text())
        .args(arguments)
        .status()
        .map_err(|source| Error::Start {
            invocation: invocation_text(tool, arguments),
            description: source.to_string(),
        })
}

fn status_error(tool: &Tool, arguments: &[String], status: ExitStatus) -> Error {
    let status_text = match status.code() {
        Some(code) => code.to_string(),
        None => status.to_string(),
    };
    Error::Status {
        invocation: invocation_text(tool, arguments),
        status: status_text,
    }
}

impl layer_tool::LayerTool for LayerTool {
    type Error = Error;

    fn try_probe_layer(&self, tool: &Tool, arguments: &[String]) -> Result<Finding, Self::Error> {
        let status = try_start_tool(tool, arguments)?;
        let maybe_finding = status
            .code()
            .map(ProbeStatus::from)
            .and_then(ProbeStatus::maybe_finding);
        match maybe_finding {
            Some(finding) => Ok(finding),
            None => Err(status_error(tool, arguments, status)),
        }
    }

    fn try_run_tool(&self, tool: &Tool, arguments: &[String]) -> Result<(), Self::Error> {
        let status = try_start_tool(tool, arguments)?;
        if status.success() {
            Ok(())
        } else {
            Err(status_error(tool, arguments, status))
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use layer_tool::LayerTool as _;

    #[test]
    fn a_tool_that_succeeds_finds_its_layer_present() -> Result<(), Error> {
        let layer_tool = LayerTool::from(());
        let tool = Tool::from("true");
        let arguments: Vec<String> = Vec::new();

        let finding = layer_tool.try_probe_layer(&tool, &arguments)?;

        assert_eq!(finding, Finding::Presence);
        Ok(())
    }

    #[test]
    fn a_tool_that_fails_is_an_error_with_its_invocation_and_status() {
        let layer_tool = LayerTool::from(());
        let tool = Tool::from("false");
        let arguments = vec!["/dev/vda2".to_owned()];

        let outcome = layer_tool.try_run_tool(&tool, &arguments);

        let expectation = Error::Status {
            invocation: "false /dev/vda2".to_owned(),
            status: "1".to_owned(),
        };
        assert_eq!(outcome, Err(expectation));
    }
}
