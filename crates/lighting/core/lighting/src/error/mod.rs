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
            Self::ColorForm { text } => write!(
                formatter,
                "the color {text} is no text of six hexadecimal digits"
            ),
            Self::PercentageRange { value } => {
                write!(
                    formatter,
                    "the percentage {value} is outside the range from 0 to 100"
                )
            }
            Self::AdjustmentForm { text } => write!(
                formatter,
                "the brightness {text} is no percentage and no change of one, such as 50, +25 or -25"
            ),
        }
    }
}

impl core::error::Error for Error {}
