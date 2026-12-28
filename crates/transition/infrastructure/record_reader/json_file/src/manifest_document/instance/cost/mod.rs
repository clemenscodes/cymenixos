use serde::Deserialize;
use transition_application::generation::cost::Cost;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CostDocument {
    Activation,
    Reboot,
    Migration,
    Installation,
}

impl From<CostDocument> for Cost {
    fn from(document: CostDocument) -> Self {
        match document {
            CostDocument::Activation => Self::Activation,
            CostDocument::Reboot => Self::Reboot,
            CostDocument::Migration => Self::Migration,
            CostDocument::Installation => Self::Installation,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_cost_decodes_from_its_name_in_snake_case() {
        let text = r#""installation""#;

        let document: Result<CostDocument, serde_json::Error> = serde_json::from_str(text);

        let cost = document.map(Cost::from).map_err(|error| error.to_string());
        assert_eq!(cost, Ok(Cost::Installation));
    }
}
