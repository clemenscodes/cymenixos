use serde::Deserialize;
use transition_application::account::Account;
use transition_application::account::identifier_source::IdentifierSource;
use transition_application::account::parts::AccountParts;
use transition_application::account::password_source::PasswordSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct AccountDocument {
    name: String,
    home: String,
    shell: String,
    #[serde(default)]
    identifier: Option<u32>,
    #[serde(default)]
    service: bool,
    #[serde(default)]
    password_file: Option<String>,
    #[serde(default)]
    groups: Vec<String>,
}

impl From<AccountDocument> for Account {
    fn from(document: AccountDocument) -> Self {
        let AccountDocument {
            name,
            home,
            shell,
            identifier,
            service,
            password_file,
            groups,
        } = document;
        let allocated_source = if service {
            IdentifierSource::ServiceAllocation
        } else {
            IdentifierSource::Allocation
        };
        let identifier_source = identifier.map_or(allocated_source, |fixed_identifier| {
            IdentifierSource::Fixed {
                identifier: fixed_identifier,
            }
        });
        let password_source = password_file.map_or(PasswordSource::Lock, |path| {
            PasswordSource::HashFile { path }
        });
        let parts = AccountParts {
            name,
            home,
            shell,
            identifier_source,
            password_source,
            group_names: groups,
        };
        Self::from(parts)
    }
}
