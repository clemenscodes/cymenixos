use crate::storage::key_presence::KeyPresence;
use domain_driven_design_core::port::DrivenPort;

pub trait KeyStore: DrivenPort {
    type Error: core::error::Error;

    fn try_read_key(&self) -> Result<KeyPresence, Self::Error>;

    fn try_create_key(&self) -> Result<String, Self::Error>;
}
