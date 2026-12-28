use serde::Deserialize;
use transition_application::storage::declaration::tool::Tool;
use transition_application::storage::declaration::tools::Tools;
use transition_application::storage::declaration::tools::parts::ToolsParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ToolsDocument {
    #[serde(default)]
    probe: Option<String>,
    #[serde(default)]
    creation: Option<String>,
    #[serde(default)]
    growth: Option<String>,
    #[serde(default)]
    migration: Option<String>,
    #[serde(default)]
    shrinkage: Option<String>,
    #[serde(default)]
    mount: Option<String>,
    #[serde(default)]
    opening: Option<String>,
    #[serde(default)]
    closing: Option<String>,
}

impl From<ToolsDocument> for Tools {
    fn from(document: ToolsDocument) -> Self {
        let ToolsDocument {
            probe,
            creation,
            growth,
            migration,
            shrinkage,
            mount,
            opening,
            closing,
        } = document;
        let parts = ToolsParts {
            probe: probe.map(Tool::from),
            creation: creation.map(Tool::from),
            growth: growth.map(Tool::from),
            migration: migration.map(Tool::from),
            shrinkage: shrinkage.map(Tool::from),
            mount: mount.map(Tool::from),
            opening: opening.map(Tool::from),
            closing: closing.map(Tool::from),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_missing_tool_and_a_null_tool_are_both_absent() -> Result<(), serde_json::Error> {
        let text = r#"{"probe": "/nix/store/a-probe/bin/probe", "growth": null}"#;
        let document: ToolsDocument = serde_json::from_str(text)?;

        let tools = Tools::from(document);

        let probe = tools.maybe_probe().map(Tool::text);
        assert_eq!(probe, Some("/nix/store/a-probe/bin/probe"));
        assert_eq!(tools.maybe_growth(), None);
        assert_eq!(tools.maybe_closing(), None);
        Ok(())
    }

    #[test]
    fn an_unknown_tool_is_an_error() {
        let text = r#"{"resize": "/nix/store/a-resize/bin/resize"}"#;

        let document: Result<ToolsDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
