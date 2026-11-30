use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Record {
        path: String,
        description: String,
    },
    FileSystem {
        path: String,
        description: String,
    },
    State {
        description: String,
    },
    AccountDatabase {
        description: String,
    },
    Profile {
        description: String,
    },
    Plan {
        path: String,
        description: String,
    },
    CostExcess {
        cost: String,
    },
    IdentifierAbsence {
        account_name: String,
    },
    PreviousGenerationAbsence,
    CurrentGenerationAbsence,
    DefaultFlavorAbsence {
        default_flavor: String,
        flavors: Vec<String>,
    },
    FlavorGenerationForm {
        path: String,
    },
}

pub(crate) fn record_error(path: &str, description: &impl fmt::Display) -> Error {
    Error::Record {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

pub(crate) fn file_system_error(path: &str, description: &impl fmt::Display) -> Error {
    Error::FileSystem {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

pub(crate) fn state_error(description: &impl fmt::Display) -> Error {
    Error::State {
        description: description.to_string(),
    }
}

pub(crate) fn profile_error(description: &impl fmt::Display) -> Error {
    Error::Profile {
        description: description.to_string(),
    }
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
                    "the state of the transitions cannot be kept: {description}"
                )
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
                    "the profile of the generations cannot be changed: {description}"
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
            Self::CurrentGenerationAbsence => {
                formatter.write_str("the machine has no current generation")
            }
            Self::DefaultFlavorAbsence {
                default_flavor,
                flavors,
            } => {
                let flavor_list = flavors.join(", ");
                write!(
                    formatter,
                    "the default flavor {default_flavor} is none of the flavors {flavor_list}"
                )
            }
            Self::FlavorGenerationForm { path } => write!(
                formatter,
                "the generation {path} is no flavor generation, a directory <machine generation>/flavors/<flavor>"
            ),
        }
    }
}

impl core::error::Error for Error {}
