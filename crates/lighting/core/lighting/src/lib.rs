#![no_std]

extern crate alloc;

pub mod action;
pub mod appearance;
pub mod brightness_adjustment;
pub mod check;
pub mod color;
pub mod configuration;
pub mod conformity;
pub mod controller;
pub mod controller_configuration;
pub mod controller_identity;
pub mod device;
pub mod direction;
pub mod identity_match;
pub mod lighting_state;
pub mod look;
pub mod mode;
pub mod mode_refresh;
pub mod mode_settings;
pub mod percentage;
pub mod range;
pub mod server_address;
pub mod zone;
pub mod zone_size;

mod error;

pub use error::Error;
