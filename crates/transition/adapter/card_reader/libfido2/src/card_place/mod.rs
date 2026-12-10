use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardPlace {
    Here,
    Machine { name: String },
}

impl fmt::Display for CardPlace {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Here => write!(formatter, "here"),
            Self::Machine { name } => write!(formatter, "{name}"),
        }
    }
}
