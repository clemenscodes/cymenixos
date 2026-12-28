#![no_std]

extern crate alloc;

pub mod disk;
pub mod extent;
pub mod sector_size;

mod error;

pub use error::Error;
