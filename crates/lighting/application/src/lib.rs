pub mod appearance;
pub mod brightness_adjustment;
pub mod color;
pub mod completion;
pub mod composition;
pub mod configuration;
pub mod controller;
pub mod controller_identity;
pub mod device;
pub mod direction;
pub mod finding;
pub mod lighting;
pub mod lighting_state;
pub mod look;
pub mod mode;
pub mod mode_refresh;
pub mod mode_settings;
pub mod outcome;
pub mod percentage;
pub mod port;
pub mod range;
pub mod server_address;
pub mod value_error;
pub mod zone;
pub mod zone_size;

mod error;
#[cfg(test)]
mod fixture;
mod round;

pub use error::Error;
