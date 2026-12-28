#![no_std]

extern crate alloc;

pub mod area;
pub mod arrangement;
pub mod comparison;
pub mod comparison_factory;
pub mod layout;
pub mod layout_factory;
pub mod observation;
pub mod slot;
pub mod state;
pub mod verdict;

mod error;
#[cfg(test)]
mod fixture;

pub use error::Error;
