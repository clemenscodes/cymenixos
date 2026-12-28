use alloc::string::String;
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    IdentifierCollision {
        account_name: String,
        identifier: u32,
        holder_name: String,
    },
    IdentifierExhaustion {
        account_name: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::IdentifierCollision {
                account_name,
                identifier,
                holder_name,
            } => write!(
                formatter,
                "account {account_name}: identifier {identifier} belongs to {holder_name}"
            ),
            Self::IdentifierExhaustion { account_name } => {
                write!(formatter, "account {account_name}: no free identifier")
            }
        }
    }
}

impl core::error::Error for Error {}
