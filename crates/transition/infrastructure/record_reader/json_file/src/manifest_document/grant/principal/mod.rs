use serde::Deserialize;
use transition_application::permission::principal::Principal;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(tag = "variant", rename_all = "snake_case", deny_unknown_fields)]
pub enum PrincipalDocument {
    Account { name: String },
    ServiceAccount { name: String },
}

impl From<PrincipalDocument> for Principal {
    fn from(document: PrincipalDocument) -> Self {
        match document {
            PrincipalDocument::Account { name } => Self::Account { name },
            PrincipalDocument::ServiceAccount { name } => Self::ServiceAccount { name },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_service_account_decodes_from_its_variant() {
        let text = r#"{"variant": "service_account", "name": "sunshine"}"#;

        let document: Result<PrincipalDocument, serde_json::Error> = serde_json::from_str(text);

        let principal = document
            .map(Principal::from)
            .map_err(|error| error.to_string());
        let expectation = Principal::ServiceAccount {
            name: "sunshine".to_owned(),
        };
        assert_eq!(principal, Ok(expectation));
    }
}
