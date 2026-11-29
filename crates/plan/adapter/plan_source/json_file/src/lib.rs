mod argument_document;
mod error;
mod invocation_document;
mod plan_document;
mod retry_document;
mod step_document;

use std::fs;
use std::path::PathBuf;

use plan_application::port::plan_source;
use plan_core_plan::plan::Plan;

pub use error::Error;
use plan_document::PlanDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlanSource {
    path: PathBuf,
}

impl From<PathBuf> for PlanSource {
    fn from(path: PathBuf) -> Self {
        Self { path }
    }
}

impl plan_source::PlanSource for PlanSource {
    type Error = Error;

    fn try_read_plan(&self) -> Result<Plan, Self::Error> {
        let path = &self.path;
        let path_text = path.display().to_string();
        let text = fs::read_to_string(path).map_err(|source| Error::Read {
            path: path_text.clone(),
            description: source.to_string(),
        })?;
        let document_text = text
            .strip_prefix("#!")
            .and_then(|interpreted_text| interpreted_text.split_once('\n'))
            .map_or(text.as_str(), |(_, remainder)| remainder);
        let document: PlanDocument =
            serde_json::from_str(document_text).map_err(|source| Error::Decode {
                path: path_text,
                description: source.to_string(),
            })?;
        Ok(Plan::from(document))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_document_with_an_interpreter_line_decodes_into_its_plan() {
        let text = r#"#!/nix/store/plan/bin/cymenixos-plan
{"steps": [{"name": "modules", "invocation": {"program": "/bin/modprobe", "arguments": [{"variant": "text", "text": "virtio_blk"}]}}, {"name": "mount", "invocation": {"program": "/bin/mount"}, "predecessors": ["modules"], "retry": {"interval_milliseconds": 100, "time_bound_milliseconds": 5000}}], "handoff": {"program": "/bin/switch_root", "arguments": [{"variant": "kernel_parameter", "parameter_name": "init"}]}}"#;
        let document_text = text
            .split_once('\n')
            .map_or(text, |(_, remainder)| remainder);

        let document: Result<PlanDocument, serde_json::Error> = serde_json::from_str(document_text);

        let plan = document.map(Plan::from).map_err(|error| error.to_string());
        let step_names: Vec<String> = plan
            .iter()
            .flat_map(Plan::steps)
            .map(|step| step.name().to_string())
            .collect();
        assert_eq!(step_names, vec!["modules", "mount"]);
    }
}
