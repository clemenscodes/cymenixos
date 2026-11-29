use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Record { path: String, description: String },
    FileSystem { path: String, description: String },
    State { description: String },
    Drift { descriptions: Vec<String> },
    AccountDatabase { description: String },
    Profile { description: String },
    Plan { path: String, description: String },
    CostExcess { cost: String },
    IdentifierAbsence { account_name: String },
    PreviousGenerationAbsence,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Record { path, description } => {
                write!(formatter, "the record {path} cannot be read: {description}")
            }
            Self::FileSystem { path, description } => write!(formatter, "{path}: {description}"),
            Self::State { description } => {
                write!(
                    formatter,
                    "the state of the machine cannot be kept: {description}"
                )
            }
            Self::Drift { descriptions } => {
                let joined = descriptions.join("; ");
                write!(formatter, "the transition refuses to continue: {joined}")
            }
            Self::AccountDatabase { description } => {
                write!(
                    formatter,
                    "the account database cannot be written: {description}"
                )
            }
            Self::Profile { description } => {
                write!(
                    formatter,
                    "the profile of the machine cannot be changed: {description}"
                )
            }
            Self::Plan { path, description } => {
                write!(
                    formatter,
                    "the plan {path} ended with an error: {description}"
                )
            }
            Self::CostExcess { cost } => write!(
                formatter,
                "the change costs {cost}, more than an activation; boot the generation instead"
            ),
            Self::IdentifierAbsence { account_name } => {
                write!(
                    formatter,
                    "the account {account_name} received no identifier"
                )
            }
            Self::PreviousGenerationAbsence => {
                formatter.write_str("the profile has no generation before the current one")
            }
        }
    }
}

impl core::error::Error for Error {}
