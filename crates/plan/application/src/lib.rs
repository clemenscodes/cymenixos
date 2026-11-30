pub mod command;
pub mod composition;
pub mod conclusion;
pub mod conductor;
pub mod kernel_parameters;
pub mod port;
pub mod program_outcome;

mod error;
#[cfg(test)]
mod fixture;

pub use error::Error;
