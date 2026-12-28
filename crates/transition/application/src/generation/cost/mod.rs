use core::fmt;

use transition_core_generation::cost;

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

impl From<Cost> for cost::Cost {
    fn from(cost: Cost) -> Self {
        match cost {
            Cost::Sameness => Self::Sameness,
            Cost::Activation => Self::Activation,
            Cost::Reboot => Self::Reboot,
            Cost::Migration => Self::Migration,
            Cost::Installation => Self::Installation,
        }
    }
}

impl From<cost::Cost> for Cost {
    fn from(cost: cost::Cost) -> Self {
        match cost {
            cost::Cost::Sameness => Self::Sameness,
            cost::Cost::Activation => Self::Activation,
            cost::Cost::Reboot => Self::Reboot,
            cost::Cost::Migration => Self::Migration,
            cost::Cost::Installation => Self::Installation,
        }
    }
}
