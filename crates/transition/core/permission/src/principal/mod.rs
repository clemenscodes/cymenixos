use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Principal {
    Account { name: String },
    ServiceAccount { name: String },
}

impl Principal {
    #[must_use]
    pub fn name(&self) -> &str {
        match self {
            Self::Account { name } | Self::ServiceAccount { name } => name,
        }
    }
}

impl fmt::Display for Principal {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Account { name } => write!(formatter, "account {name}"),
            Self::ServiceAccount { name } => {
                write!(formatter, "service account {name}")
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_account_reads_as_account_with_its_name() {
        let principal = Principal::Account {
            name: "alice".to_owned(),
        };

        let text = principal.to_string();

        assert_eq!(text, "account alice");
    }

    #[test]
    fn a_service_account_reads_as_service_account_with_its_name() {
        let principal = Principal::ServiceAccount {
            name: "sunshine".to_owned(),
        };

        let text = principal.to_string();

        assert_eq!(text, "service account sunshine");
    }
}
