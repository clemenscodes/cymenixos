use serde::Deserialize;
use transition_core_account::account::Account;
use transition_core_account::account::AccountParts;
use transition_core_account::identifier_source::IdentifierSource;
use transition_core_account::password_source::PasswordSource;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct AccountDocument {
    name: String,
    home: String,
    shell: String,
    #[serde(default)]
    identifier: Option<u32>,
    #[serde(default)]
    password_file: Option<String>,
}

impl From<AccountDocument> for Account {
    fn from(document: AccountDocument) -> Self {
        let AccountDocument {
            name,
            home,
            shell,
            identifier,
            password_file,
        } = document;
        let identifier_source = identifier.map_or(IdentifierSource::Allocation, |number| {
            IdentifierSource::Fixed { number }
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
        };
        Self::from(parts)
    }
}
