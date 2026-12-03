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
    PreviousHomeAbsence,
    HomeAbsence {
        path: String,
    },
    PackageStore {
        store_path: String,
        description: String,
    },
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
            Self::Record {
                path: _,
                description,
            } => write!(formatter, "record: {description}"),
            Self::FileSystem { path, description } => write!(formatter, "{path}: {description}"),
            Self::State { description } => write!(formatter, "state: {description}"),
            Self::AccountDatabase { description } => {
                write!(formatter, "account database: {description}")
            }
            Self::Profile { description } => write!(formatter, "profile: {description}"),
            Self::Plan {
                path: _,
                description,
            } => write!(formatter, "plan failed: {description}"),
            Self::CostExcess { cost } => write!(formatter, "change needs {cost}, use boot"),
            Self::IdentifierAbsence { account_name } => {
                write!(formatter, "account {account_name}: no identifier")
            }
            Self::PreviousGenerationAbsence => formatter.write_str("no previous generation"),
            Self::PreviousHomeAbsence => formatter.write_str("no previous home generation"),
            Self::HomeAbsence { path } => write!(formatter, "{path}: no home generation"),
            Self::PackageStore {
                store_path: _,
                description,
            } => write!(formatter, "build failed: {description}"),
            Self::CurrentGenerationAbsence => formatter.write_str("no current generation"),
            Self::DefaultFlavorAbsence {
                default_flavor,
                flavors,
            } => {
                let flavor_list = flavors.join(", ");
                write!(
                    formatter,
                    "default flavor {default_flavor} not among {flavor_list}"
                )
            }
            Self::FlavorGenerationForm { path } => write!(
                formatter,
                "{path}: not <machine generation>/flavors/<flavor>"
            ),
        }
    }
}

impl core::error::Error for Error {}
