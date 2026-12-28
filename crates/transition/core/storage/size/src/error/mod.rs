use alloc::string::String;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Notation { text: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Notation { text } => {
                write!(formatter, "size {text} is neither an amount nor a share")
            }
        }
    }
}

impl core::error::Error for Error {}

impl Layer for Error {
    type Layer = DomainLayer;
}
