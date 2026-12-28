use core::fmt;

const HERE_ARGUMENT: &str = "here";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum TokenLocation {
    Here,
    Machine { name: String },
}

impl From<&str> for TokenLocation {
    fn from(argument: &str) -> Self {
        if argument == HERE_ARGUMENT {
            return Self::Here;
        }
        Self::Machine {
            name: argument.to_owned(),
        }
    }
}

impl fmt::Display for TokenLocation {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Here => write!(formatter, "the card here"),
            Self::Machine { name } => write!(formatter, "the card in {name}"),
        }
    }
}

impl TokenLocation {
    #[must_use]
    pub fn argument(&self) -> &str {
        match self {
            Self::Here => HERE_ARGUMENT,
            Self::Machine { name } => name,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_argument_here_is_the_card_plugged_into_this_machine() {
        let argument = "here";

        let location = TokenLocation::from(argument);

        assert_eq!(location, TokenLocation::Here);
    }

    #[test]
    fn any_other_argument_names_the_machine_of_a_forwarded_card() {
        let argument = "nani";

        let location = TokenLocation::from(argument);

        assert_eq!(location.argument(), "nani");
    }
}
