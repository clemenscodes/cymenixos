use serde::Deserialize;
use transition_core_permission::principal::Principal;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(tag = "variant", rename_all = "snake_case", deny_unknown_fields)]
pub enum PrincipalDocument {
    Account { name: String },
    ServiceIdentity { name: String },
}

impl From<PrincipalDocument> for Principal {
    fn from(document: PrincipalDocument) -> Self {
        match document {
            PrincipalDocument::Account { name } => Self::Account { name },
            PrincipalDocument::ServiceIdentity { name } => Self::ServiceIdentity { name },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_service_identity_decodes_from_its_variant() {
        let text = r#"{"variant": "service_identity", "name": "sunshine"}"#;

        let document: Result<PrincipalDocument, serde_json::Error> = serde_json::from_str(text);

        let principal = document
            .map(Principal::from)
            .map_err(|error| error.to_string());
        let expectation = Principal::ServiceIdentity {
            name: "sunshine".to_owned(),
        };
        assert_eq!(principal, Ok(expectation));
    }
}
