#![no_std]

extern crate alloc;

pub mod decimal;
pub mod quantity;
pub mod share;
pub mod size;

mod error;

pub use error::Error;
