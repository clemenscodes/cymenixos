use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum UpdateStep {
    Realisation,
    Comparison,
    Elevation,
}

impl fmt::Display for UpdateStep {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Realisation => formatter.write_str("build"),
            Self::Comparison => formatter.write_str("comparison"),
            Self::Elevation => formatter.write_str("privilege elevation"),
        }
    }
}
