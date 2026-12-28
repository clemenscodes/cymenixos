use core::fmt;

use transition_application::port::card_reader::CardRoute;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardLocation {
    Here,
    Machine { name: String },
    Route { route: CardRoute },
}

impl fmt::Display for CardLocation {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Here => write!(formatter, "here"),
            Self::Machine { name } => write!(formatter, "{name}"),
            Self::Route { route } => write!(formatter, "{}", route.name),
        }
    }
}
