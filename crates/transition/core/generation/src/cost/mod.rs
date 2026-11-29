use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum Cost {
    #[default]
    Sameness,
    Activation,
    Reboot,
    Migration,
    Installation,
}

impl fmt::Display for Cost {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let name = match self {
            Self::Sameness => "no change",
            Self::Activation => "an activation",
            Self::Reboot => "a reboot",
            Self::Migration => "a migration",
            Self::Installation => "an installation",
        };
        formatter.write_str(name)
    }
}
