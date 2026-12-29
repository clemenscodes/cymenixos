use core::cell::RefCell;
use std::collections::BTreeMap;

use crate::firmware_image::FirmwareImage;
use crate::fixture::error::FixtureError;
use crate::port::card_reader::CardRoute;
use crate::port::remote_host::DeploymentPreparation;
use crate::port::remote_host::ImagePresence;
use crate::port::remote_host::InstallationPassphrase;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::remote_host::RemoteInstallation;
use crate::port::remote_host::answer_absence::AnswerAbsence;
use crate::port::remote_host::host_presence::HostPresence;
use crate::port::remote_host::probe_outcome::ProbeOutcome;
use crate::storage::secret_copy::SecretCopy;

pub const FIRMWARE_DIGEST: &str =
    "0000000000000000000000000000000000000000000000000000000000000000";

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct RemoteHostFixture {
    error_phase: RefCell<Option<String>>,
    requests: RefCell<Vec<String>>,
    challenge: RefCell<String>,
    unlock_lines: RefCell<Vec<String>>,
    image_presence: RefCell<Option<ImagePresence>>,
    silences: RefCell<BTreeMap<String, u32>>,
}

impl RemoteHostFixture {
    pub fn fail_in_phase(&self, phase: &str) {
        *self.error_phase.borrow_mut() = Some(phase.to_owned());
    }

    pub fn mark_image_presence(&self, presence: ImagePresence) {
        *self.image_presence.borrow_mut() = Some(presence);
    }

    pub fn set_silence(&self, phase: &str, probes: u32) {
        self.silences.borrow_mut().insert(phase.to_owned(), probes);
    }

    fn silence(&self, phase: &str) -> bool {
        let mut silences = self.silences.borrow_mut();
        let Some(probes) = silences.get_mut(phase).filter(|probes| **probes > 0) else {
            return false;
        };
        *probes -= 1;
        true
    }

    fn probe_outcome<Answer>(&self, phase: &str, answer: Answer) -> ProbeOutcome<Answer> {
        if self.silence(phase) {
            return ProbeOutcome::Absence(AnswerAbsence {
                program: "probe".to_owned(),
                report: format!("{phase} silent"),
            });
        }
        ProbeOutcome::Answer(answer)
    }

    fn host_presence(&self, phase: &str) -> HostPresence {
        if self.silence(phase) {
            HostPresence::Presence
        } else {
            HostPresence::Absence
        }
    }

    pub fn requests(&self) -> Vec<String> {
        self.requests.borrow().clone()
    }

    pub fn set_challenge(&self, challenge: &str) {
        *self.challenge.borrow_mut() = challenge.to_owned();
    }

    pub fn unlock_lines(&self) -> Vec<String> {
        self.unlock_lines.borrow().clone()
    }

    fn try_record(&self, phase: &str, description: String) -> Result<(), FixtureError> {
        self.requests.borrow_mut().push(description);
        if self.error_phase.borrow().as_deref() == Some(phase) {
            return Err(FixtureError::from(format!("{phase} refused")));
        }
        Ok(())
    }
}

fn address_text(address: &RemoteAddress) -> String {
    format!("{}:{}", address.host, address.port)
}

impl RemoteHost for RemoteHostFixture {
    type Error = FixtureError;

    fn account(&self) -> &'static str {
        "root"
    }

    fn try_read_image_presence(
        &self,
        _: &RemoteAddress,
        _: &str,
    ) -> Result<ImagePresence, Self::Error> {
        Ok(self
            .image_presence
            .borrow()
            .unwrap_or(ImagePresence::Absence))
    }

    fn try_send_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error> {
        let description = format!("image {image} to {}", address_text(address));
        self.try_record("image", description)
    }

    fn try_send_image_secrets(
        &self,
        address: &RemoteAddress,
        secrets: &[SecretCopy],
    ) -> Result<(), Self::Error> {
        let targets: Vec<&str> = secrets
            .iter()
            .map(|secret| secret.target.as_str())
            .collect();
        let description = format!(
            "image secrets {} to {}",
            targets.join(" "),
            address_text(address)
        );
        self.try_record("image secrets", description)
    }

    fn try_start_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error> {
        self.try_record(
            "start",
            format!("start {image} on {}", address_text(address)),
        )
    }

    fn try_retain_source_keys(&self, _: &RemoteAddress) -> Result<ProbeOutcome<()>, Self::Error> {
        Ok(self.probe_outcome("source keys", ()))
    }

    fn try_read_source_presence(&self, _: &RemoteAddress) -> Result<HostPresence, Self::Error> {
        Ok(self.host_presence("source"))
    }

    fn try_read_presence(&self, _: &RemoteAddress) -> Result<HostPresence, Self::Error> {
        Ok(self.host_presence("presence"))
    }

    fn try_probe_image(&self, _: &RemoteAddress) -> Result<ProbeOutcome<()>, Self::Error> {
        Ok(self.probe_outcome("image", ()))
    }

    fn try_check_image_generation(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("session", format!("session {}", address_text(address)))
    }

    fn try_reach_image_cards(&self, address: &RemoteAddress) -> Result<CardRoute, Self::Error> {
        self.try_record("cards", format!("cards of {}", address_text(address)))?;
        Ok(CardRoute {
            name: address.host.clone(),
            program: "ssh".to_owned(),
            arguments: vec![format!("root@{}", address.host)],
        })
    }

    fn try_send_preparation(
        &self,
        address: &RemoteAddress,
        preparation: &DeploymentPreparation,
    ) -> Result<(), Self::Error> {
        let description = format!(
            "preparation {} to {}",
            preparation.generation,
            address_text(address)
        );
        self.try_record("preparation", description)
    }

    fn try_send_copy(
        &self,
        address: &RemoteAddress,
        directory: &str,
    ) -> Result<String, Self::Error> {
        let description = format!("copy {directory} to {}", address_text(address));
        self.try_record("copy", description)?;
        let name = directory.rsplit('/').next().unwrap_or(directory);
        Ok(format!("/run/cymenixos/deployment/copies/{name}"))
    }

    fn try_install(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Self::Error> {
        let passphrase_text = match &installation.passphrase {
            Some(InstallationPassphrase::File { path }) => format!(" with {path}"),
            Some(InstallationPassphrase::Keys { text }) => format!(" with keys {text}"),
            None => String::new(),
        };
        let description = format!(
            "installation {} over {} on {}{passphrase_text}",
            installation.generation,
            installation.overwrites.join(" "),
            address_text(address)
        );
        self.try_record("installation", description)
    }

    fn try_admit_keys(&self, address: &RemoteAddress, keys: &str) -> Result<(), Self::Error> {
        let description = format!("admission {keys} on {}", address_text(address));
        self.try_record("admission", description)
    }

    fn try_remove_keys(&self, address: &RemoteAddress, keys: &str) -> Result<(), Self::Error> {
        let description = format!("removal {keys} on {}", address_text(address));
        self.try_record("removal", description)
    }

    fn try_send_generation(
        &self,
        address: &RemoteAddress,
        generation: &str,
    ) -> Result<(), Self::Error> {
        let description = format!("generation {generation} to {}", address_text(address));
        self.try_record("generation", description)
    }

    fn try_switch(&self, address: &RemoteAddress, generation: &str) -> Result<(), Self::Error> {
        let description = format!("switch {} to {generation}", address_text(address));
        self.try_record("switch", description)
    }

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("restart", format!("restart {}", address_text(address)))
    }

    fn try_power_off(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("power off", format!("power off {}", address_text(address)))
    }

    fn try_read_challenge(&self, address: &RemoteAddress) -> Result<String, Self::Error> {
        self.try_record("challenge", format!("challenge {}", address_text(address)))?;
        Ok(self.challenge.borrow().clone())
    }

    fn try_read_firmware_digest(
        &self,
        address: &RemoteAddress,
        image: &FirmwareImage,
    ) -> Result<String, Self::Error> {
        let path = &image.path;
        self.try_record(
            "firmware",
            format!("firmware {} {path}", address_text(address)),
        )?;
        Ok(FIRMWARE_DIGEST.to_owned())
    }

    fn try_probe_endpoint(
        &self,
        address: &RemoteAddress,
    ) -> Result<ProbeOutcome<String>, Self::Error> {
        self.try_record("endpoint", format!("endpoint {}", address_text(address)))?;
        let challenge = self.challenge.borrow().clone();
        Ok(self.probe_outcome("endpoint", challenge))
    }

    fn try_probe_admission(&self, _: &RemoteAddress) -> Result<ProbeOutcome<()>, Self::Error> {
        Ok(self.probe_outcome("admission", ()))
    }

    fn try_open_shell(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("shell", format!("shell {}", address_text(address)))
    }

    fn try_send_unlock_line(&self, address: &RemoteAddress, line: &str) -> Result<(), Self::Error> {
        self.try_record("unlock", format!("unlock {}", address_text(address)))?;
        self.unlock_lines.borrow_mut().push(line.to_owned());
        Ok(())
    }
}
