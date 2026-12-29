pub mod answer_absence;
pub mod host_presence;
pub mod probe_outcome;

use crate::firmware_image::FirmwareImage;
use crate::port::card_reader::CardRoute;
use crate::storage::secret_copy::SecretCopy;
use crate::window_heading::WindowHeading;
use host_presence::HostPresence;
use probe_outcome::ProbeOutcome;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RemoteAddress {
    pub host: String,
    pub port: u16,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ImagePresence {
    Presence,
    Staleness,
    Absence,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum InstallationPassphrase {
    File { path: String },
    Keys { text: String },
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RemoteInstallation {
    pub window_heading: WindowHeading,
    pub generation: String,
    pub closure: String,
    pub overwrites: Vec<String>,
    pub key_file: Option<String>,
    pub passphrase: Option<InstallationPassphrase>,
    pub secrets: Vec<SecretCopy>,
    pub copies: Vec<SecretCopy>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeploymentPreparation {
    pub generation: String,
    pub closure: String,
}

pub trait RemoteHost {
    type Error: core::error::Error;

    fn account(&self) -> &str;

    fn try_read_image_presence(
        &self,
        address: &RemoteAddress,
        image: &str,
    ) -> Result<ImagePresence, Self::Error>;

    fn try_send_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error>;

    fn try_send_image_secrets(
        &self,
        address: &RemoteAddress,
        secrets: &[SecretCopy],
    ) -> Result<(), Self::Error>;

    fn try_start_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error>;

    fn try_retain_source_keys(
        &self,
        address: &RemoteAddress,
    ) -> Result<ProbeOutcome<()>, Self::Error>;

    fn try_read_source_presence(
        &self,
        address: &RemoteAddress,
    ) -> Result<HostPresence, Self::Error>;

    fn try_read_presence(&self, address: &RemoteAddress) -> Result<HostPresence, Self::Error>;

    fn try_probe_image(&self, address: &RemoteAddress) -> Result<ProbeOutcome<()>, Self::Error>;

    fn try_check_image_generation(&self, address: &RemoteAddress) -> Result<(), Self::Error>;

    fn try_reach_image_cards(&self, address: &RemoteAddress) -> Result<CardRoute, Self::Error>;

    fn try_send_preparation(
        &self,
        address: &RemoteAddress,
        preparation: &DeploymentPreparation,
    ) -> Result<(), Self::Error>;

    fn try_send_copy(
        &self,
        address: &RemoteAddress,
        directory: &str,
    ) -> Result<String, Self::Error>;

    fn try_install(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Self::Error>;

    fn try_send_generation(
        &self,
        address: &RemoteAddress,
        generation: &str,
    ) -> Result<(), Self::Error>;

    fn try_switch(&self, address: &RemoteAddress, generation: &str) -> Result<(), Self::Error>;

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error>;

    fn try_power_off(&self, address: &RemoteAddress) -> Result<(), Self::Error>;

    fn try_admit_keys(&self, address: &RemoteAddress, keys: &str) -> Result<(), Self::Error>;

    fn try_remove_keys(&self, address: &RemoteAddress, keys: &str) -> Result<(), Self::Error>;

    fn try_read_challenge(&self, address: &RemoteAddress) -> Result<String, Self::Error>;

    fn try_read_firmware_digest(
        &self,
        address: &RemoteAddress,
        image: &FirmwareImage,
    ) -> Result<String, Self::Error>;

    fn try_probe_endpoint(
        &self,
        address: &RemoteAddress,
    ) -> Result<ProbeOutcome<String>, Self::Error>;

    fn try_probe_admission(&self, address: &RemoteAddress)
    -> Result<ProbeOutcome<()>, Self::Error>;

    fn try_open_shell(&self, address: &RemoteAddress) -> Result<(), Self::Error>;

    fn try_send_unlock_line(&self, address: &RemoteAddress, line: &str) -> Result<(), Self::Error>;
}
