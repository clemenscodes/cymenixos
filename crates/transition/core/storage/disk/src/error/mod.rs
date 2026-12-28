use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    SectorSize { byte_count: u64 },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::SectorSize { byte_count } => write!(
                formatter,
                "sector size {byte_count} bytes, neither 512 nor 4096 bytes"
            ),
        }
    }
}

impl core::error::Error for Error {}

impl Layer for Error {
    type Layer = DomainLayer;
}
