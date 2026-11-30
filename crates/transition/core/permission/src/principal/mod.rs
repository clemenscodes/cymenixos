use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Principal {
    Account { name: String },
    ServiceIdentity { name: String },
}

impl Principal {
    #[must_use]
    pub fn name(&self) -> &str {
        match self {
            Self::Account { name } | Self::ServiceIdentity { name } => name,
        }
    }
}

impl fmt::Display for Principal {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Account { name } => write!(formatter, "the account {name}"),
            Self::ServiceIdentity { name } => {
                write!(formatter, "the service identity {name}")
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_account_reads_as_the_account_with_its_name() {
        let principal = Principal::Account {
            name: "alice".to_owned(),
        };

        let text = principal.to_string();

        assert_eq!(text, "the account alice");
    }

    #[test]
    fn a_service_identity_reads_as_the_service_identity_with_its_name() {
        let principal = Principal::ServiceIdentity {
            name: "sunshine".to_owned(),
        };

        let text = principal.to_string();

        assert_eq!(text, "the service identity sunshine");
    }
}
