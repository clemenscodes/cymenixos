#![no_std]

extern crate alloc;

pub mod closure;
pub mod digest;
pub mod location;
pub mod locations;
pub mod package;
pub mod record;
pub mod rewriting;
pub mod tree;

mod error;

pub use error::Error;
