use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Finding {
    ServerConnection {
        server: String,
        description: String,
    },
    ServerExchange {
        server: String,
        description: String,
    },
    ControllerConfiguration {
        controller_name: String,
        description: String,
    },
    ControllerUpdate {
        controller_name: String,
        description: String,
    },
    ModeAbsence {
        controller_name: String,
        mode_name: String,
    },
    Omission {
        server: String,
        controller_names: Vec<String>,
    },
}

impl fmt::Display for Finding {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ServerConnection {
                server: _,
                description,
            } => write!(formatter, "{description}"),
            Self::ServerExchange {
                server,
                description,
            } => write!(formatter, "{server}: {description}"),
            Self::ControllerConfiguration {
                controller_name,
                description,
            }
            | Self::ControllerUpdate {
                controller_name,
                description,
            } => write!(formatter, "{controller_name}: {description}"),
            Self::ModeAbsence {
                controller_name,
                mode_name,
            } => write!(formatter, "{controller_name}: no mode {mode_name}"),
            Self::Omission {
                server,
                controller_names,
            } => {
                let names = if controller_names.is_empty() {
                    "all devices".to_owned()
                } else {
                    controller_names.join(", ")
                };
                write!(formatter, "{server}: unchanged: {names}")
            }
        }
    }
}
