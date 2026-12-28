mod principal;

use serde::Deserialize;
use transition_application::permission::grant::Grant;
use transition_application::permission::grant::parts::GrantParts;

use principal::PrincipalDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct GrantDocument {
    principal: PrincipalDocument,
    resource_name: String,
    kind_name: String,
    actions: Vec<String>,
    #[serde(default)]
    condition_description: Option<String>,
    #[serde(default)]
    role_name: Option<String>,
    mechanisms: Vec<String>,
}

impl From<GrantDocument> for Grant {
    fn from(document: GrantDocument) -> Self {
        let GrantDocument {
            principal,
            resource_name,
            kind_name,
            actions,
            condition_description,
            role_name,
            mechanisms,
        } = document;
        let parts = GrantParts {
            principal: principal.into(),
            resource_name,
            kind_name,
            action_names: actions,
            condition_description,
            role_name,
            mechanism_names: mechanisms,
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_grant_decodes_with_its_condition_its_role_and_its_mechanisms() {
        let text = r#"{"principal": {"variant": "account", "name": "alice"}, "resource_name": "audio", "kind_name": "audio", "actions": ["use"], "condition_description": "in an active local session", "role_name": "desktop", "mechanisms": ["session_access_control_list"]}"#;

        let document: Result<GrantDocument, serde_json::Error> = serde_json::from_str(text);

        let line = document
            .map(|grant_document| Grant::from(grant_document).to_string())
            .map_err(|error| error.to_string());
        let expectation = "account alice: audio.use, role desktop, \
             in an active local session, by session_access_control_list";
        assert_eq!(line, Ok(expectation.to_owned()));
    }

    #[test]
    fn a_field_the_format_does_not_know_is_an_error() {
        let text = r#"{"principal": {"variant": "account", "name": "alice"}, "resource_name": "kvm", "kind_name": "kvm", "actions": ["use"], "mechanisms": ["device_group"], "path": []}"#;

        let document: Result<GrantDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
