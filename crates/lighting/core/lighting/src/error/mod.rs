use alloc::string::String;
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    ColorForm { text: String },
    PercentageRange { value: i64 },
    AdjustmentForm { text: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ColorForm { text } => write!(formatter, "color {text}: not six hex digits"),
            Self::PercentageRange { value } => {
                write!(formatter, "percentage {value}: outside 0 to 100")
            }
            Self::AdjustmentForm { text } => write!(
                formatter,
                "brightness {text}: not a percentage or change such as 50, +25 or -25"
            ),
        }
    }
}

impl core::error::Error for Error {}
