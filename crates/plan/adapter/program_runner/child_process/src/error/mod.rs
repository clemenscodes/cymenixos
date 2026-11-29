use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    pub(crate) program: String,
    pub(crate) description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self {
            program,
            description,
        } = self;
        write!(
            formatter,
            "the program {program} cannot start: {description}"
        )
    }
}

impl core::error::Error for Error {}
