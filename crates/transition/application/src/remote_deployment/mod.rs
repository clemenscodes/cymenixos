mod card_secret;
pub mod deployment_machine;
mod host_wait;
pub mod machine_artifacts;
pub mod parts;

use core::fmt;

use crate::Error;
use crate::card::access::card_seal::CardSeal;
use crate::card::race::CardRace;
use crate::card::roll::CardCoverage;
use crate::card::roll::card_fingerprint;
use crate::card::roll::try_call_roll;
use crate::firmware_image::FirmwareImage;
use crate::flavor::generation::FlavorGeneration;
use crate::flavor::generation::parts::FlavorGenerationParts;
use crate::network_wake::WakeRequest;
use crate::network_wake::try_send_wake;
use crate::passphrase_choice::try_choose_passphrase;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardRoute;
use crate::port::card_reader::CredentialAbsence;
use crate::port::package_store::ConfigurationOutput;
use crate::port::package_store::ConfigurationRequest;
use crate::port::package_store::PackageStore;
use crate::port::program_runner::ProgramRunner;
use crate::port::record_reader::RecordReader as _;
use crate::port::remote_host::DeploymentPreparation;
use crate::port::remote_host::ImagePresence;
use crate::port::remote_host::InstallationPassphrase;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::remote_host::RemoteInstallation;
use crate::port::secret::encryption::SecretEncryption;
use crate::port::source::broadcast::BroadcastSource;
use crate::port::source::reference::ReferenceSource;
use crate::port::storage::declaration_source::DeclarationSource;
use crate::port::storage::report_sink::ReportSink;
use crate::reference::Reference;
use crate::reference::reference_instance::ReferenceInstance;
use crate::reference::setting_value::SettingValue;
use crate::remote_unlock::UnlockPorts;
use crate::remote_unlock::derived_key;
use crate::remote_unlock::try_answer_challenge;
use crate::storage::composition::StorageComposition;
use crate::storage::declaration::Declaration;
use crate::storage::declaration::enrollment::Enrollment;
use crate::storage::declaration::unlocking::Unlocking;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::secret_copy::SecretCopy;
use crate::synchronizer::record_path;
use crate::window_heading::DeploymentPart;
use crate::window_heading::DeploymentWindows;
use crate::window_heading::WindowHeading;
use crate::window_heading::set_window_heading;
use card_secret::CardSecret;
use deployment_machine::DeploymentMachine;
use host_wait::HostWait;
use machine_artifacts::MachineArtifacts;
use parts::RemoteDeploymentParts;

const ATTRIBUTE_SEPARATOR: char = '#';
const IMAGE_FILE: &str = "memory.tar";
const REFERENCE_NAME: &str = "reference";
const INTERFACE_KEY: &str = "system.hardware.network_interfaces.(interface)";
const ADDRESS_SETTING: &str = "hardware_address";
const WAKE_SETTING: &str = "wake";
const MAGIC_PACKET_TEXT: &str = "\"magic_packet\"";
const WAKE_REPETITIONS: usize = 3;

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum RestartKind {
    #[default]
    Warm,
    Cold,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeploymentRequest {
    pub address: RemoteAddress,
    pub machine: DeploymentMachine,
    pub image_secrets: Vec<SecretCopy>,
    pub key_file: Option<String>,
    pub passphrase_file: Option<String>,
    pub secrets: Vec<SecretCopy>,
    pub copies: Vec<String>,
    pub card_coverage: CardCoverage,
    pub restart_kind: RestartKind,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AdmissionRequest {
    pub address: RemoteAddress,
    pub location: String,
    pub build_arguments: Vec<String>,
    pub card_coverage: CardCoverage,
    pub maybe_firmware_image: Option<String>,
}

fn card_keys(
    card_secrets: &[CardSecret],
    passphrase: &str,
    maybe_firmware_digest: Option<&str>,
) -> Vec<String> {
    let mut keys = Vec::new();
    for card_secret in card_secrets {
        let key = derived_key(passphrase, &card_secret.secret, maybe_firmware_digest);
        if !keys.contains(&key) {
            keys.push(key);
        }
    }
    keys
}

pub struct RemoteDeployment<C: StorageComposition> {
    remote_host: C::RemoteHost,
    package_store: C::PackageStore,
    declaration_source: C::DeclarationSource,
    card_race: CardRace<C>,
    passphrase_source: C::PassphraseSource,
    secret_encryption: C::SecretEncryption,
    program_runner: C::ProgramRunner,
    reference_source: C::ReferenceSource,
    wake_sender: C::WakeSender,
    broadcast_source: C::BroadcastSource,
    report_sink: C::ReportSink,
    record_reader: C::RecordReader,
    clock: C::Clock,
    activity_log: C::ActivityLog,
}

impl<C: StorageComposition> From<RemoteDeploymentParts<C>> for RemoteDeployment<C> {
    fn from(parts: RemoteDeploymentParts<C>) -> Self {
        let RemoteDeploymentParts {
            remote_host,
            package_store,
            declaration_source,
            card_race,
            passphrase_source,
            secret_encryption,
            program_runner,
            reference_source,
            wake_sender,
            broadcast_source,
            report_sink,
            record_reader,
            clock,
            activity_log,
        } = parts;
        Self {
            remote_host,
            package_store,
            declaration_source,
            card_race,
            passphrase_source,
            secret_encryption,
            program_runner,
            reference_source,
            wake_sender,
            broadcast_source,
            report_sink,
            record_reader,
            clock,
            activity_log,
        }
    }
}

fn remote_error(phase: &str, description: &impl fmt::Display) -> Error {
    Error::RemoteHost {
        phase: phase.to_owned(),
        description: description.to_string(),
    }
}

fn declared_enrollment(declaration: &Declaration) -> Option<&Enrollment> {
    declaration
        .maybe_unlocking()
        .and_then(|unlocking| unlocking.maybe_enrollment())
}

fn declared_serials(declaration: &Declaration) -> Vec<String> {
    declaration
        .disks()
        .iter()
        .map(|disk| disk.serial().text().to_owned())
        .collect()
}

fn setting_text<'a>(instance: &'a ReferenceInstance, name: &str) -> Option<&'a str> {
    instance
        .values()
        .iter()
        .find(|value| value.path().iter().map(String::as_str).eq([name]))
        .map(SettingValue::value_text)
}

fn wake_addresses(reference: &Reference) -> Vec<String> {
    let Some(node) = reference
        .nodes()
        .iter()
        .find(|node| node.key() == INTERFACE_KEY)
    else {
        return Vec::new();
    };
    node.instances()
        .iter()
        .filter(|instance| {
            setting_text(instance, WAKE_SETTING)
                .is_some_and(|wake| wake.contains(MAGIC_PACKET_TEXT))
        })
        .filter_map(|instance| setting_text(instance, ADDRESS_SETTING))
        .map(|address| address.trim_matches('"').to_owned())
        .collect()
}

#[must_use]
pub fn image_archive(image: &str) -> String {
    let archive = std::path::Path::new(image)
        .extension()
        .is_some_and(|extension| extension.eq_ignore_ascii_case("tar"));
    if archive {
        image.to_owned()
    } else {
        format!("{}/{IMAGE_FILE}", image.trim_end_matches('/'))
    }
}

fn try_check_location(location: &str) -> Result<(), Error> {
    if location.contains(ATTRIBUTE_SEPARATOR) {
        return Ok(());
    }
    let description =
        format!("{location} names no machine, such as {location}{ATTRIBUTE_SEPARATOR}oro");
    Err(remote_error("realisation", &description))
}

impl<C: StorageComposition> RemoteDeployment<C> {
    fn host_wait(&self) -> HostWait<'_, C> {
        HostWait {
            remote_host: &self.remote_host,
            clock: &self.clock,
            activity_log: &self.activity_log,
        }
    }

    fn try_realise_output(
        &self,
        location: &str,
        build_arguments: &[String],
        output: ConfigurationOutput,
    ) -> Result<String, Error> {
        let configuration = ConfigurationRequest {
            location: Some(location.to_owned()),
            build_arguments: build_arguments.to_vec(),
            output,
        };
        self.package_store
            .try_realise_configuration(&configuration)
            .map_err(|error| remote_error("realisation", &error))
    }

    fn try_realise_machine(&self, machine: &DeploymentMachine) -> Result<MachineArtifacts, Error> {
        match machine {
            DeploymentMachine::Realisation {
                generation,
                image,
                closure,
            } => Ok(MachineArtifacts {
                generation: generation.clone(),
                image: image_archive(image),
                closure: closure.clone(),
            }),
            DeploymentMachine::Configuration {
                location,
                build_arguments,
            } => {
                try_check_location(location)?;
                let generation = self.try_realise_output(
                    location,
                    build_arguments,
                    ConfigurationOutput::Generation,
                )?;
                let closure = self.try_realise_output(
                    location,
                    build_arguments,
                    ConfigurationOutput::Closure,
                )?;
                let memory_image = self.try_realise_output(
                    location,
                    build_arguments,
                    ConfigurationOutput::MemoryImage,
                )?;
                Ok(MachineArtifacts {
                    generation,
                    image: format!("{memory_image}/{IMAGE_FILE}"),
                    closure,
                })
            }
        }
    }

    fn try_read_declaration(&self, generation: &str) -> Result<Option<Declaration>, Error> {
        let presence = self
            .declaration_source
            .try_read_declaration_presence(generation)
            .map_err(|error| remote_error("declaration", &error))?;
        match presence {
            DeclarationPresence::Absence => return Ok(None),
            DeclarationPresence::Presence => {}
        }
        self.declaration_source
            .try_read_declaration(generation)
            .map(Some)
            .map_err(|error| remote_error("declaration", &error))
    }

    fn try_read_enrollment_passphrase(&self, enrollment: &Enrollment) -> Result<String, Error> {
        match enrollment.maybe_passphrase() {
            Some(secret) => {
                let content = self
                    .program_runner
                    .try_read_program_output(
                        secret.decryption().text(),
                        &secret.decryption_arguments(),
                    )
                    .map_err(|error| remote_error("enrollment", &error))?;
                String::from_utf8(content).map_err(|error| remote_error("enrollment", &error))
            }
            None => try_choose_passphrase(
                &self.passphrase_source,
                &self.activity_log,
                "Enter the new disk passphrase.",
            )
            .map_err(|error| remote_error("enrollment", &error)),
        }
    }

    fn try_read_firmware_digest(
        &self,
        address: &RemoteAddress,
        enrollment: &Enrollment,
    ) -> Result<Option<String>, Error> {
        enrollment
            .maybe_firmware()
            .map(|image| self.remote_host.try_read_firmware_digest(address, image))
            .transpose()
            .map_err(|error| remote_error("firmware", &error))
    }

    fn try_read_card_secrets(
        &self,
        address: &RemoteAddress,
        enrollment: &Enrollment,
        coverage: CardCoverage,
        routes: &[CardRoute],
        maybe_windows: Option<&DeploymentWindows>,
    ) -> Result<Vec<CardSecret>, Error> {
        let absence = CredentialAbsence::Creation;
        let mut card_secrets = Vec::new();
        for (index, card) in enrollment.cards().iter().enumerate() {
            if let Some(windows) = maybe_windows {
                set_window_heading(&windows.heading(
                    &address.host,
                    DeploymentPart::Enrollment,
                    index,
                ));
            }
            let challenge = CardChallenge {
                relying_party: card.relying_party().to_owned(),
                salt: card.salt().to_owned(),
            };
            let gathering = CardGathering::Collection {
                card_count: card.fingerprints().len(),
            };
            let answers: Vec<CardSecret> = if let Some(sealing) = card.maybe_sealing() {
                self.card_race
                    .try_read_secret_pairs(&challenge, sealing.salt(), absence, gathering, routes)
                    .map_err(|error| remote_error("enrollment", &error))?
                    .into_iter()
                    .map(|pair| CardSecret {
                        secret: pair.secret,
                        maybe_sealing_secret: Some(pair.sealing_secret),
                    })
                    .collect()
            } else {
                self.card_race
                    .try_read_secrets(&challenge, absence, gathering, routes)
                    .map_err(|error| remote_error("enrollment", &error))?
                    .into_iter()
                    .map(|secret| CardSecret {
                        secret,
                        maybe_sealing_secret: None,
                    })
                    .collect()
            };
            let secrets: Vec<String> = answers.iter().map(|answer| answer.secret.clone()).collect();
            let notes = try_call_roll(card.fingerprints(), &secrets, coverage)?;
            for note in &notes {
                self.report_sink.record_line(note);
            }
            card_secrets.extend(answers);
        }
        if card_secrets.is_empty() {
            return Err(remote_error(
                "enrollment",
                &"no card answers the enrollment",
            ));
        }
        Ok(card_secrets)
    }

    fn try_report_seals(
        &self,
        card_secrets: &[CardSecret],
        passphrase: &str,
        maybe_firmware_digest: Option<&str>,
    ) -> Result<(), Error> {
        for card_secret in card_secrets {
            let Some(sealing_secret) = &card_secret.maybe_sealing_secret else {
                continue;
            };
            let sealing_key = derived_key(passphrase, sealing_secret, maybe_firmware_digest);
            let recipient = self
                .secret_encryption
                .try_derive_recipient(&sealing_key)
                .map_err(|error| remote_error("sealing", &error))?;
            let seal = CardSeal {
                maybe_fingerprint: Some(card_fingerprint(&card_secret.secret)),
                recipient,
            };
            let line = seal.to_string();
            self.report_sink.record_line(&line);
        }
        Ok(())
    }

    fn card_signature(&self, generation: &str) -> bool {
        let flavors_path = record_path(generation, "flavors");
        let Ok(flavor_record) = self.record_reader.try_read_flavor_record(&flavors_path) else {
            return false;
        };
        let flavor_generation = FlavorGeneration::from(FlavorGenerationParts {
            machine_generation: generation.to_owned(),
            flavor: flavor_record.default_flavor().to_owned(),
        });
        let boot_path = record_path(&flavor_generation.to_string(), "boot");
        self.record_reader
            .try_read_boot_record(&boot_path)
            .is_ok_and(|record| record.card_signature())
    }

    fn deployment_windows(
        &self,
        request: &DeploymentRequest,
        maybe_declaration: Option<&Declaration>,
        generation: &str,
    ) -> DeploymentWindows {
        let file_passphrase = request.passphrase_file.is_some() || request.key_file.is_some();
        let remote_unlock = maybe_declaration
            .and_then(Declaration::maybe_unlocking)
            .is_some_and(Unlocking::remote_unlock);
        let maybe_enrollment = maybe_declaration
            .and_then(declared_enrollment)
            .filter(|_| !file_passphrase);
        let (passphrase, enrollment, unlock) = match maybe_enrollment {
            Some(enrollment) => {
                let passphrase = 2;
                (
                    passphrase,
                    enrollment.cards().len(),
                    usize::from(remote_unlock) * 2,
                )
            }
            None => (0, 0, 0),
        };
        let installation = if self.card_signature(generation) {
            2
        } else {
            0
        };
        let typed_passphrase =
            maybe_enrollment.is_some_and(|enrollment| enrollment.maybe_passphrase().is_none());
        DeploymentWindows {
            passphrase,
            enrollment,
            installation,
            unlock,
            typed_passphrase,
        }
    }

    fn try_enroll_cards(
        &self,
        address: &RemoteAddress,
        enrollment: &Enrollment,
        coverage: CardCoverage,
        windows: &DeploymentWindows,
    ) -> Result<String, Error> {
        let route = self
            .remote_host
            .try_reach_image_cards(address)
            .map_err(|error| remote_error("image cards", &error))?;
        set_window_heading(&windows.heading(&address.host, DeploymentPart::Passphrase, 0));
        let passphrase = self.try_read_enrollment_passphrase(enrollment)?;
        let maybe_digest = self.try_read_firmware_digest(address, enrollment)?;
        let routes = [route];
        let card_secrets =
            self.try_read_card_secrets(address, enrollment, coverage, &routes, Some(windows))?;
        self.try_report_seals(&card_secrets, &passphrase, maybe_digest.as_deref())?;
        Ok(card_keys(&card_secrets, &passphrase, maybe_digest.as_deref()).join("\n"))
    }

    fn try_choose_passphrase(
        &self,
        request: &DeploymentRequest,
        maybe_declaration: Option<&Declaration>,
        windows: &DeploymentWindows,
    ) -> Result<Option<InstallationPassphrase>, Error> {
        if let Some(path) = &request.passphrase_file {
            return Ok(Some(InstallationPassphrase::File { path: path.clone() }));
        }
        if request.key_file.is_some() {
            return Ok(None);
        }
        let Some(enrollment) = maybe_declaration.and_then(declared_enrollment) else {
            return Ok(None);
        };
        let text =
            self.try_enroll_cards(&request.address, enrollment, request.card_coverage, windows)?;
        Ok(Some(InstallationPassphrase::Keys { text }))
    }

    fn try_start_image(&self, request: &DeploymentRequest, image: &str) -> Result<(), Error> {
        let address = &request.address;
        let host = &self.remote_host;
        host.try_send_image(address, image)
            .map_err(|error| remote_error("image transfer", &error))?;
        if !request.image_secrets.is_empty() {
            host.try_send_image_secrets(address, &request.image_secrets)
                .map_err(|error| remote_error("image secrets", &error))?;
        }
        self.host_wait().try_retain_source_keys(address)?;
        host.try_start_image(address, image)
            .map_err(|error| remote_error("image start", &error))
    }

    fn try_read_request_enrollment(&self, request: &AdmissionRequest) -> Result<Enrollment, Error> {
        try_check_location(&request.location)?;
        let generation = self.try_realise_output(
            &request.location,
            &request.build_arguments,
            ConfigurationOutput::Generation,
        )?;
        let maybe_declaration = self.try_read_declaration(&generation)?;
        maybe_declaration
            .as_ref()
            .and_then(declared_enrollment)
            .cloned()
            .ok_or_else(|| {
                let description = format!("the unlocking of {} enrolls no card", request.location);
                remote_error("admission", &description)
            })
    }

    fn try_measure_request_image(
        &self,
        request: &AdmissionRequest,
        enrollment: &Enrollment,
    ) -> Result<Option<String>, Error> {
        let Some(path) = &request.maybe_firmware_image else {
            return Ok(None);
        };
        let Some(firmware) = enrollment.maybe_firmware() else {
            let description = format!("the unlocking of {} names no firmware", request.location);
            return Err(remote_error("firmware", &description));
        };
        let image = FirmwareImage {
            path: path.clone(),
            measurement: firmware.measurement.clone(),
        };
        image.try_measure(&self.program_runner).map(Some)
    }

    pub fn try_admit(&self, request: &AdmissionRequest) -> Result<(), Error> {
        let enrollment = self.try_read_request_enrollment(request)?;
        let maybe_image_digest = self.try_measure_request_image(request, &enrollment)?;
        let address = &request.address;
        let maybe_digest = self.try_read_firmware_digest(address, &enrollment)?;
        let passphrase = self.try_read_enrollment_passphrase(&enrollment)?;
        let coverage = request.card_coverage;
        let card_secrets = self.try_read_card_secrets(address, &enrollment, coverage, &[], None)?;
        let mut keys = card_keys(&card_secrets, &passphrase, maybe_digest.as_deref());
        let reported_digest = maybe_image_digest.as_deref().or(maybe_digest.as_deref());
        self.try_report_seals(&card_secrets, &passphrase, reported_digest)?;
        if let Some(image_digest) = &maybe_image_digest {
            keys.extend(card_keys(&card_secrets, &passphrase, Some(image_digest)));
            let host = &address.host;
            let line = if maybe_digest.as_ref() == Some(image_digest) {
                format!("the flash of {host} measures as the image")
            } else {
                format!("the flash of {host} measures differently from the image")
            };
            self.report_sink.record_line(&line);
        }
        self.remote_host
            .try_admit_keys(address, &keys.join("\n"))
            .map_err(|error| remote_error("admission", &error))
    }

    pub fn try_revoke(&self, request: &AdmissionRequest) -> Result<(), Error> {
        let enrollment = self.try_read_request_enrollment(request)?;
        let maybe_image_digest = self.try_measure_request_image(request, &enrollment)?;
        let address = &request.address;
        let maybe_digest = self.try_read_firmware_digest(address, &enrollment)?;
        let (Some(image_digest), Some(digest)) = (maybe_image_digest, maybe_digest) else {
            return Err(remote_error("revocation", &"no firmware image to revoke"));
        };
        if image_digest == digest {
            let description = format!("{} runs that firmware image", address.host);
            return Err(remote_error("revocation", &description));
        }
        let passphrase = self.try_read_enrollment_passphrase(&enrollment)?;
        let coverage = request.card_coverage;
        let card_secrets = self.try_read_card_secrets(address, &enrollment, coverage, &[], None)?;
        let valid_keys = card_keys(&card_secrets, &passphrase, Some(&digest)).join("\n");
        let former_keys = card_keys(&card_secrets, &passphrase, Some(&image_digest)).join("\n");
        self.remote_host
            .try_remove_keys(address, &format!("{valid_keys}\n\n{former_keys}"))
            .map_err(|error| remote_error("revocation", &error))
    }

    fn try_read_wake_addresses(&self, generation: &str) -> Result<Vec<String>, Error> {
        let path = format!("{generation}/{REFERENCE_NAME}");
        self.reference_source
            .try_read_reference(&path)
            .map(|reference| wake_addresses(&reference))
            .map_err(|error| remote_error("reference", &error))
    }

    fn try_start_installation(
        &self,
        address: &RemoteAddress,
        restart_kind: RestartKind,
        hardware_addresses: &[String],
    ) -> Result<(), Error> {
        let host = &self.remote_host;
        if restart_kind == RestartKind::Warm {
            return host
                .try_restart(address)
                .map_err(|error| remote_error("restart", &error));
        }
        self.host_wait().try_power_off(address)?;
        for hardware_address in hardware_addresses {
            let request = WakeRequest {
                hardware_address: hardware_address.clone(),
                broadcast: None,
            };
            for _ in 0..WAKE_REPETITIONS {
                try_send_wake(&self.wake_sender, &self.broadcast_source, &request)?;
            }
        }
        Ok(())
    }

    pub fn try_deploy(&self, request: &DeploymentRequest) -> Result<Vec<String>, Error> {
        let artifacts = self.try_realise_machine(&request.machine)?;
        let maybe_declaration = self.try_read_declaration(&artifacts.generation)?;
        let hardware_addresses = match request.restart_kind {
            RestartKind::Warm => Vec::new(),
            RestartKind::Cold => self.try_read_wake_addresses(&artifacts.generation)?,
        };
        if request.restart_kind == RestartKind::Cold && hardware_addresses.is_empty() {
            return Err(remote_error(
                "cold start",
                &"--cold-start wakes the machine by a magic packet, \
                  which no network interface of the machine declares",
            ));
        }
        if request.restart_kind == RestartKind::Cold {
            let broadcasts = self
                .broadcast_source
                .try_read_broadcasts()
                .map_err(|error| remote_error("cold start", &error))?;
            if broadcasts.is_empty() {
                return Err(remote_error(
                    "cold start",
                    &"--cold-start sends its magic packet to a broadcast address, \
                      which no network of this machine has",
                ));
            }
        }
        let address = &request.address;
        let host = &self.remote_host;
        let preparation = DeploymentPreparation {
            generation: artifacts.generation.clone(),
            closure: artifacts.closure.clone(),
        };
        let image_presence = host
            .try_read_image_presence(address, &artifacts.image)
            .map_err(|error| remote_error("image presence", &error))?;
        match image_presence {
            ImagePresence::Presence => {}
            ImagePresence::Staleness | ImagePresence::Absence => {
                self.try_start_image(request, &artifacts.image)?;
                self.host_wait().try_await_image(address)?;
            }
        }
        let windows =
            self.deployment_windows(request, maybe_declaration.as_ref(), &artifacts.generation);
        let passphrase =
            self.try_choose_passphrase(request, maybe_declaration.as_ref(), &windows)?;
        let remote_unlock = maybe_declaration
            .as_ref()
            .and_then(Declaration::maybe_unlocking)
            .is_some_and(Unlocking::remote_unlock);
        let card_unlock =
            remote_unlock && matches!(passphrase, Some(InstallationPassphrase::Keys { .. }));
        let overwrites = maybe_declaration
            .as_ref()
            .map(declared_serials)
            .unwrap_or_default();
        let installation = RemoteInstallation {
            window_heading: windows.heading(&address.host, DeploymentPart::Installation, 0),
            generation: artifacts.generation,
            closure: artifacts.closure,
            overwrites,
            key_file: request.key_file.clone(),
            passphrase,
            secrets: request.secrets.clone(),
            copies: Vec::new(),
        };
        host.try_send_preparation(address, &preparation)
            .map_err(|error| remote_error("preparation", &error))?;
        let mut installation = installation;
        for directory in &request.copies {
            let source = host
                .try_send_copy(address, directory)
                .map_err(|error| remote_error("copy transfer", &error))?;
            installation.copies.push(SecretCopy {
                source,
                target: directory.clone(),
            });
        }
        host.try_install(address, &installation)
            .map_err(|error| remote_error("installation", &error))?;
        self.try_start_installation(address, request.restart_kind, &hardware_addresses)?;
        if !card_unlock {
            return Ok(Vec::new());
        }
        let challenge_text = self.host_wait().try_await_endpoint(address)?;
        let ports = UnlockPorts {
            remote_host: &self.remote_host,
            card_race: &self.card_race,
            passphrase_source: &self.passphrase_source,
        };
        set_window_heading(&windows.heading(&address.host, DeploymentPart::Unlock, 0));
        try_answer_challenge(&ports, address, &challenge_text)?;
        set_window_heading(&WindowHeading::default());
        self.host_wait().try_await_admission(address)?;
        host.try_open_shell(address)
            .map_err(|error| remote_error("shell", &error))?;
        Ok(Vec::new())
    }
}

#[cfg(test)]
mod tests {
    use core::cell::RefCell;
    use std::rc::Rc;

    use super::*;
    use crate::port::card_reader::card_reach::CardReach;
    use std::collections::BTreeMap;

    use crate::fixture::activity_log::ActivityLogFixture;
    use crate::fixture::card_race::card_race_factory;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::clock::ClockFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::package_store::PackageStoreFixture;
    use crate::fixture::program_runner::ProgramRunnerFixture;
    use crate::fixture::record_reader::RecordReaderFixture;
    use crate::fixture::remote_host::FIRMWARE_DIGEST;
    use crate::fixture::remote_host::RemoteHostFixture;
    use crate::fixture::secret::encryption::SecretEncryptionFixture;
    use crate::fixture::source::broadcast::BroadcastSourceFixture;
    use crate::fixture::source::passphrase::PassphraseSourceFixture;
    use crate::fixture::source::reference::ReferenceSourceFixture;
    use crate::fixture::storage::declaration_factory::declaration_factory;
    use crate::fixture::storage::declaration_factory::enrolled_declaration_factory;
    use crate::fixture::storage::journal::StorageJournal;
    use crate::fixture::storage::storage_fake::StorageFake;
    use crate::fixture::storage::storage_fake::StorageFakeParts;
    use crate::fixture::storage::world::StorageWorld;
    use crate::fixture::wake_sender::WakeSenderFixture;
    use crate::reference::parts::ReferenceParts;
    use crate::reference::reference_instance::parts::ReferenceInstanceParts;
    use crate::reference::reference_node::ReferenceNode;
    use crate::reference::reference_node::parts::ReferenceNodeParts;
    use crate::reference::setting_value::parts::SettingValueParts;
    use crate::reference::value_origin::ValueOrigin;
    use crate::storage::declaration::enrollment::card::Card;
    use crate::storage::declaration::enrollment::card::parts::CardParts;
    use crate::storage::declaration::enrollment::card::sealing::Sealing;
    use crate::storage::declaration::enrollment::parts::EnrollmentParts;
    use crate::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
    use crate::storage::declaration::enrollment::passphrase_secret::parts::PassphraseSecretParts;
    use crate::storage::declaration::tool::Tool;

    #[test]
    fn an_image_given_as_the_directory_of_its_build_is_its_archive() {
        let directory = image_archive("/nix/store/a-memory-image");
        let slash = image_archive("/nix/store/a-memory-image/");
        let archive = image_archive("/nix/store/a-memory-image/memory.tar");

        assert_eq!(directory, "/nix/store/a-memory-image/memory.tar");
        assert_eq!(slash, "/nix/store/a-memory-image/memory.tar");
        assert_eq!(archive, "/nix/store/a-memory-image/memory.tar");
    }

    const FLAKE: &str = "/home/owner/oro#oro";
    const SALT: &str = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";

    const SEALING_SALT: &str = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=";
    const HARDWARE_ADDRESS: &str = "2c:f0:5d:cd:37:1e";
    const BROADCAST: &str = "192.0.2.255";
    const DECRYPTION: &str = "/nix/store/a-secrets/bin/card_decryption";

    fn setting_value(name: &str, value_text: &str) -> SettingValue {
        SettingValue::from(SettingValueParts {
            path: vec![name.to_owned()],
            owner: "port".to_owned(),
            value_text: value_text.to_owned(),
            origin: ValueOrigin::Configuration,
        })
    }

    fn interface_reference(wake_text: &str) -> Reference {
        let instance = ReferenceInstance::from(ReferenceInstanceParts {
            entry_names: BTreeMap::from([("interface".to_owned(), "wired".to_owned())]),
            adapter: None,
            values: vec![
                setting_value("hardware_address", &format!("\"{HARDWARE_ADDRESS}\"")),
                setting_value("wake", wake_text),
            ],
        });
        let node = ReferenceNode::from(ReferenceNodeParts {
            key: INTERFACE_KEY.to_owned(),
            variant: "port".to_owned(),
            cardinality: None,
            cost: None,
            description: None,
            settings: Vec::new(),
            collection: Vec::new(),
            adapters: Vec::new(),
            instances: vec![instance],
        });
        Reference::from(ReferenceParts { nodes: vec![node] })
    }

    fn empty_reference() -> Reference {
        Reference::from(ReferenceParts { nodes: Vec::new() })
    }

    fn realised_request() -> DeploymentRequest {
        DeploymentRequest {
            address: RemoteAddress {
                host: "192.0.2.1".to_owned(),
                port: 22,
            },
            machine: DeploymentMachine::Realisation {
                generation: "/nix/store/a-generation".to_owned(),
                image: "/nix/store/a-image/memory.tar".to_owned(),
                closure: "/nix/store/a-closure".to_owned(),
            },
            image_secrets: Vec::new(),
            key_file: None,
            passphrase_file: None,
            secrets: Vec::new(),
            copies: Vec::new(),
            card_coverage: CardCoverage::Every,
            restart_kind: RestartKind::Warm,
        }
    }

    fn configured_request(location: &str) -> DeploymentRequest {
        DeploymentRequest {
            machine: DeploymentMachine::Configuration {
                location: location.to_owned(),
                build_arguments: Vec::new(),
            },
            ..realised_request()
        }
    }

    fn enrolled_declaration() -> Declaration {
        named_declaration(BTreeMap::new())
    }

    fn named_declaration(card_fingerprints: BTreeMap<String, String>) -> Declaration {
        card_declaration(card_fingerprints, None)
    }

    fn sealed_declaration() -> Declaration {
        let sealing = Sealing::from(SEALING_SALT.to_owned());
        card_declaration(BTreeMap::new(), Some(sealing))
    }

    fn enrollment_parts(
        card_fingerprints: BTreeMap<String, String>,
        sealing: Option<Sealing>,
    ) -> EnrollmentParts {
        let card = Card::from(CardParts {
            relying_party: "oro".to_owned(),
            salt: SALT.to_owned(),
            fingerprints: card_fingerprints,
            sealing,
        });
        EnrollmentParts {
            cards: vec![card],
            passphrase: Some(PassphraseSecret::from(PassphraseSecretParts {
                source: "/nix/store/a-passphrase.age".to_owned(),
                name: "unlocking/passphrase".to_owned(),
                decryption: Tool::from(DECRYPTION),
            })),
            firmware: None,
            addition: Tool::from("/nix/store/a-luks-addition/bin/luks-addition"),
            removal: Tool::from("/nix/store/a-luks-removal/bin/luks-removal"),
        }
    }

    fn card_declaration(
        card_fingerprints: BTreeMap<String, String>,
        sealing: Option<Sealing>,
    ) -> Declaration {
        let parts = enrollment_parts(card_fingerprints, sealing);
        enrolled_declaration_factory(Enrollment::from(parts))
    }

    fn deployment_factory(
        error_phase: Option<&str>,
        declaration: Declaration,
    ) -> RemoteDeployment<CompositionFixture> {
        referenced_deployment_factory(error_phase, declaration, empty_reference())
    }

    fn referenced_deployment_factory(
        error_phase: Option<&str>,
        declaration: Declaration,
        reference: Reference,
    ) -> RemoteDeployment<CompositionFixture> {
        let remote_host = RemoteHostFixture::default();
        remote_host.set_challenge(&format!("oro {SALT}"));
        if let Some(phase) = error_phase {
            remote_host.fail_in_phase(phase);
        }
        let mut package_store = PackageStoreFixture::default();
        package_store.insert_configuration(FLAKE, "/nix/store/a-generation");
        let journal = Rc::new(RefCell::new(StorageJournal::default()));
        let report_sink = StorageFake::from(StorageFakeParts {
            declaration: declaration.clone(),
            table: None,
            world: Rc::new(StorageWorld::default()),
            journal: Rc::clone(&journal),
        });
        let declaration_source = StorageFake::from(StorageFakeParts {
            declaration,
            table: None,
            world: Rc::new(StorageWorld::default()),
            journal,
        });
        let mut reference_source = ReferenceSourceFixture::default();
        reference_source.insert_reference("/nix/store/a-generation/reference", reference);
        let program_runner = ProgramRunnerFixture::default();
        program_runner.insert_output(DECRYPTION, b"sealed-passphrase");
        RemoteDeployment::from(RemoteDeploymentParts {
            remote_host,
            package_store,
            declaration_source,
            card_race: card_race_factory(
                CardReach::Everywhere,
                CardReaderFixture::with_secrets(&["first", "second"]),
            ),
            passphrase_source: PassphraseSourceFixture {
                passphrase: "typed-passphrase".to_owned(),
            },
            secret_encryption: SecretEncryptionFixture::default(),
            program_runner,
            reference_source,
            wake_sender: WakeSenderFixture::default(),
            broadcast_source: BroadcastSourceFixture::from(&[BROADCAST][..]),
            report_sink,
            record_reader: RecordReaderFixture::default(),
            clock: ClockFixture::default(),
            activity_log: ActivityLogFixture::default(),
        })
    }

    fn installation_request(requests: &[String]) -> Option<String> {
        requests
            .iter()
            .find(|request| request.starts_with("installation"))
            .cloned()
    }

    fn first_and_absent_cards() -> BTreeMap<String, String> {
        BTreeMap::from([
            ("matcha".to_owned(), card_fingerprint("first")),
            ("sequwitie".to_owned(), card_fingerprint("absent")),
        ])
    }

    #[test]
    fn a_deployment_whose_named_card_does_not_answer_fails_before_it_installs() {
        let deployment = deployment_factory(None, named_declaration(first_and_absent_cards()));

        let outcome = deployment.try_deploy(&realised_request());

        let description = "the named cards sequwitie did not answer; plug them in, \
                           or admit their absence with --partial-cards"
            .to_owned();
        assert_eq!(outcome, Err(Error::Card { description }));
        assert!(!deployment.remote_host.requests().iter().any(|request| {
            request.starts_with("preparation") || request.starts_with("installation")
        }));
    }

    #[test]
    fn a_partial_deployment_names_every_card_that_answered_and_every_absent_one() {
        let deployment = deployment_factory(None, named_declaration(first_and_absent_cards()));
        let request = DeploymentRequest {
            card_coverage: CardCoverage::Partial,
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(Vec::new()));
        let second = card_fingerprint("second");
        let lines = vec![
            "the card matcha answered".to_owned(),
            format!(
                "a card without a name answered with the fingerprint {second}; \
                 name it as cards.<name>.fingerprint = \"{second}\""
            ),
            "the named cards sequwitie did not answer and stay without a key".to_owned(),
        ];
        assert_eq!(deployment.report_sink.journal_lines(), lines);
    }

    #[test]
    fn an_admission_whose_named_card_does_not_answer_sends_no_key() {
        let deployment = deployment_factory(None, named_declaration(first_and_absent_cards()));

        let outcome = deployment.try_admit(&admission_request(FLAKE));

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.requests(), Vec::<String>::new());
    }

    fn cold_request() -> DeploymentRequest {
        DeploymentRequest {
            restart_kind: RestartKind::Cold,
            ..realised_request()
        }
    }

    #[test]
    fn a_cold_start_of_a_machine_that_wakes_by_magic_packet_powers_it_off_and_wakes_it() {
        let reference = interface_reference("[\"magic_packet\"]");
        let deployment = referenced_deployment_factory(None, declaration_factory(), reference);

        let outcome = deployment.try_deploy(&cold_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        assert_eq!(
            requests.last().map(String::as_str),
            Some("power off 192.0.2.1:22")
        );
        assert!(
            !requests
                .iter()
                .any(|request| request.starts_with("restart"))
        );
        let targets: Vec<String> = deployment
            .wake_sender
            .packets()
            .into_iter()
            .map(|(_, target)| target)
            .collect();
        assert_eq!(targets, vec![format!("{BROADCAST}:9"); WAKE_REPETITIONS]);
    }

    #[test]
    fn a_deployment_without_a_cold_start_restarts_a_machine_that_wakes_by_magic_packet() {
        let reference = interface_reference("[\"magic_packet\"]");
        let deployment = referenced_deployment_factory(None, declaration_factory(), reference);

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        assert_eq!(
            requests.last().map(String::as_str),
            Some("restart 192.0.2.1:22")
        );
        assert_eq!(deployment.wake_sender.packets(), Vec::new());
    }

    #[test]
    fn a_cold_start_from_a_machine_without_a_broadcast_address_fails_before_it_installs() {
        let reference = interface_reference("[\"magic_packet\"]");
        let mut deployment = referenced_deployment_factory(None, declaration_factory(), reference);
        deployment.broadcast_source = BroadcastSourceFixture::from(&[] as &[&str]);

        let outcome = deployment.try_deploy(&cold_request());

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.requests(), Vec::<String>::new());
    }

    #[test]
    fn a_cold_start_of_a_machine_that_wakes_by_no_magic_packet_fails_before_it_installs() {
        let reference = interface_reference("[\"unicast\"]");
        let deployment = referenced_deployment_factory(None, declaration_factory(), reference);

        let outcome = deployment.try_deploy(&cold_request());

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.requests(), Vec::<String>::new());
        assert_eq!(deployment.wake_sender.packets(), Vec::new());
    }

    #[test]
    fn a_deployment_starts_the_image_installs_and_restarts_in_order() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let expectation = vec![
            "image /nix/store/a-image/memory.tar to 192.0.2.1:22",
            "start /nix/store/a-image/memory.tar on 192.0.2.1:22",
            "session 192.0.2.1:22",
            "preparation /nix/store/a-generation to 192.0.2.1:22",
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22",
            "restart 192.0.2.1:22",
        ];
        assert_eq!(deployment.remote_host.requests(), expectation);
    }

    #[test]
    fn a_deployment_of_a_flake_builds_the_generation_its_closure_and_its_image() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_deploy(&configured_request(FLAKE));

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        assert_eq!(
            requests.first().map(String::as_str),
            Some("image /nix/store/a-generation-memory/memory.tar to 192.0.2.1:22")
        );
        assert_eq!(
            requests.get(3).map(String::as_str),
            Some("preparation /nix/store/a-generation to 192.0.2.1:22")
        );
        let outputs: Vec<ConfigurationOutput> = deployment
            .package_store
            .configurations()
            .iter()
            .map(|configuration| configuration.output)
            .collect();
        assert_eq!(
            outputs,
            vec![
                ConfigurationOutput::Generation,
                ConfigurationOutput::Closure,
                ConfigurationOutput::MemoryImage,
            ]
        );
    }

    #[test]
    fn a_flake_without_a_machine_is_refused_before_anything_is_sent() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_deploy(&configured_request("/home/owner/oro"));

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.requests(), Vec::<String>::new());
    }

    #[test]
    fn a_machine_whose_unlocking_enrolls_cards_installs_with_the_key_of_every_card() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let keys = format!(
            "{}\n{}",
            derived_key("sealed-passphrase", "first", None),
            derived_key("sealed-passphrase", "second", None)
        );
        let installation = format!(
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22 with keys {keys}"
        );
        assert_eq!(
            installation_request(&deployment.remote_host.requests()),
            Some(installation)
        );
        assert_eq!(
            deployment.card_race.card_reader().credentials(),
            vec!["oro where absent".to_owned()]
        );
        assert_eq!(
            deployment.card_race.card_reader().gatherings(),
            vec![
                CardGathering::Collection { card_count: 0 },
                CardGathering::Race
            ]
        );
        assert_eq!(
            deployment.program_runner.programs(),
            vec![format!(
                "{DECRYPTION} /nix/store/a-passphrase.age unlocking/passphrase"
            )]
        );
    }

    #[test]
    fn a_card_that_seals_installs_with_its_key_and_names_its_recipient_in_one_touch() {
        let deployment = deployment_factory(None, sealed_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let keys = format!(
            "{}\n{}",
            derived_key("sealed-passphrase", "first", None),
            derived_key("sealed-passphrase", "second", None)
        );
        let installation = format!(
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22 with keys {keys}"
        );
        assert_eq!(
            installation_request(&deployment.remote_host.requests()),
            Some(installation)
        );
        let seal = |secret: &str| {
            let sealing_key = derived_key("sealed-passphrase", &format!("{secret} sealing"), None);
            format!(
                "card {} seals for recipient of {sealing_key}",
                card_fingerprint(secret)
            )
        };
        let seal_lines: Vec<String> = deployment
            .report_sink
            .journal_lines()
            .into_iter()
            .filter(|line| line.contains(" seals for "))
            .collect();
        assert_eq!(seal_lines, vec![seal("first"), seal("second")]);
        assert_eq!(
            deployment.card_race.card_reader().sealing_salts(),
            vec![SEALING_SALT.to_owned()]
        );
    }

    #[test]
    fn a_deployment_races_the_cards_of_the_system_in_memory_once_its_session_answers() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        let session = requests
            .iter()
            .position(|request| request == "session 192.0.2.1:22");
        let cards = requests
            .iter()
            .position(|request| request == "cards of 192.0.2.1:22");
        assert!(session.is_some() && cards.is_some() && session < cards);
        let route_names: Vec<Vec<String>> = deployment
            .card_race
            .card_reader()
            .routes()
            .iter()
            .map(|routes| routes.iter().map(|route| route.name.clone()).collect())
            .collect();
        assert_eq!(route_names.first(), Some(&vec!["192.0.2.1".to_owned()]));
    }

    fn admission_request(location: &str) -> AdmissionRequest {
        AdmissionRequest {
            address: RemoteAddress {
                host: "192.0.2.1".to_owned(),
                port: 22,
            },
            location: location.to_owned(),
            build_arguments: Vec::new(),
            card_coverage: CardCoverage::Every,
            maybe_firmware_image: None,
        }
    }

    fn image_request() -> AdmissionRequest {
        AdmissionRequest {
            maybe_firmware_image: Some("/home/owner/image.rom".to_owned()),
            ..admission_request(FLAKE)
        }
    }

    fn measured_deployment(image_digest: &str) -> RemoteDeployment<CompositionFixture> {
        let enrollment = Enrollment::from(EnrollmentParts {
            firmware: Some(FirmwareImage {
                path: "/dev/mtd0".to_owned(),
                measurement: Tool::from("/nix/store/a-firmware-measurement"),
            }),
            ..enrollment_parts(BTreeMap::new(), None)
        });
        let declaration = enrolled_declaration_factory(enrollment);
        let deployment = deployment_factory(None, declaration);
        let output = image_digest.as_bytes();
        deployment.program_runner.insert_output("sh", output);
        deployment
    }

    #[test]
    fn an_admission_of_a_firmware_image_sends_the_keys_of_the_running_firmware_before_its_own() {
        let image_digest = "a".repeat(64);
        let deployment = measured_deployment(&image_digest);

        let outcome = deployment.try_admit(&image_request());

        assert_eq!(outcome, Ok(()));
        let key =
            |secret: &str, digest: &str| derived_key("sealed-passphrase", secret, Some(digest));
        let keys = [
            key("first", FIRMWARE_DIGEST),
            key("second", FIRMWARE_DIGEST),
            key("first", &image_digest),
            key("second", &image_digest),
        ]
        .join("\n");
        assert_eq!(
            deployment.remote_host.requests(),
            vec![
                "firmware 192.0.2.1:22 /dev/mtd0".to_owned(),
                format!("admission {keys} on 192.0.2.1:22")
            ]
        );
    }

    #[test]
    fn an_admission_reports_whether_the_flash_measures_as_the_image() {
        let conforming_deployment = measured_deployment(FIRMWARE_DIGEST);
        let foreign_deployment = measured_deployment(&"a".repeat(64));

        let conforming_outcome = conforming_deployment.try_admit(&image_request());
        let foreign_outcome = foreign_deployment.try_admit(&image_request());

        assert_eq!(conforming_outcome, Ok(()));
        assert_eq!(foreign_outcome, Ok(()));
        let conforming_lines = conforming_deployment.report_sink.journal_lines();
        let foreign_lines = foreign_deployment.report_sink.journal_lines();
        assert_eq!(
            conforming_lines.last().map(String::as_str),
            Some("the flash of 192.0.2.1 measures as the image")
        );
        assert_eq!(
            foreign_lines.last().map(String::as_str),
            Some("the flash of 192.0.2.1 measures differently from the image")
        );
    }

    #[test]
    fn an_admission_of_a_firmware_image_a_machine_does_not_measure_is_an_error() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_admit(&image_request());

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.requests(), Vec::<String>::new());
    }

    #[test]
    fn a_revocation_sends_the_valid_keys_apart_from_the_keys_of_the_former_image() {
        let image_digest = "a".repeat(64);
        let deployment = measured_deployment(&image_digest);

        let outcome = deployment.try_revoke(&image_request());

        assert_eq!(outcome, Ok(()));
        let key =
            |secret: &str, digest: &str| derived_key("sealed-passphrase", secret, Some(digest));
        let keys = format!(
            "{}\n{}\n\n{}\n{}",
            key("first", FIRMWARE_DIGEST),
            key("second", FIRMWARE_DIGEST),
            key("first", &image_digest),
            key("second", &image_digest)
        );
        assert_eq!(
            deployment.remote_host.requests().last(),
            Some(&format!("removal {keys} on 192.0.2.1:22"))
        );
    }

    #[test]
    fn a_revocation_of_the_firmware_the_machine_runs_sends_no_key() {
        let deployment = measured_deployment(FIRMWARE_DIGEST);

        let outcome = deployment.try_revoke(&image_request());

        assert!(outcome.is_err());
        assert_eq!(
            deployment.remote_host.requests(),
            vec!["firmware 192.0.2.1:22 /dev/mtd0".to_owned()]
        );
    }

    #[test]
    fn an_admission_sends_the_key_of_every_plugged_card_to_the_running_machine() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_admit(&admission_request(FLAKE));

        assert_eq!(outcome, Ok(()));
        let keys = format!(
            "{}\n{}",
            derived_key("sealed-passphrase", "first", None),
            derived_key("sealed-passphrase", "second", None)
        );
        assert_eq!(
            deployment.remote_host.requests(),
            vec![format!("admission {keys} on 192.0.2.1:22")]
        );
        assert_eq!(
            deployment.card_race.card_reader().credentials(),
            vec!["oro where absent".to_owned()]
        );
    }

    #[test]
    fn an_admission_of_a_machine_without_cards_sends_nothing() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_admit(&admission_request(FLAKE));

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.requests(), Vec::<String>::new());
    }

    #[test]
    fn a_deployment_of_a_machine_with_cards_unlocks_it_and_opens_a_shell_after_its_restart() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        let tail: Vec<&str> = requests
            .iter()
            .rev()
            .take(4)
            .rev()
            .map(String::as_str)
            .collect();
        assert_eq!(
            tail,
            vec![
                "restart 192.0.2.1:22",
                "endpoint 192.0.2.1:22",
                "unlock 192.0.2.1:22",
                "shell 192.0.2.1:22"
            ]
        );
    }

    #[test]
    fn the_unlocking_after_the_restart_asks_the_owner_for_the_passphrase() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let lines = deployment.remote_host.unlock_lines();
        let keys = format!(
            "key:{} {}",
            derived_key("typed-passphrase", "first", None),
            derived_key("typed-passphrase", "second", None)
        );
        assert_eq!(lines, vec![keys]);
    }

    #[test]
    fn a_passphrase_file_of_the_owner_replaces_the_enrollment() {
        let deployment = deployment_factory(None, enrolled_declaration());
        let request = DeploymentRequest {
            passphrase_file: Some("/home/owner/passphrase".to_owned()),
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(Vec::new()));
        assert_eq!(
            deployment.card_race.card_reader().credentials(),
            Vec::<String>::new()
        );
        assert_eq!(
            installation_request(&deployment.remote_host.requests()).as_deref(),
            Some(
                "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22 \
                 with /home/owner/passphrase"
            )
        );
    }

    #[test]
    fn a_running_image_of_an_earlier_deployment_receives_the_installation_at_once() {
        let deployment = deployment_factory(None, declaration_factory());
        deployment
            .remote_host
            .mark_image_presence(ImagePresence::Presence);

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let expectation = vec![
            "preparation /nix/store/a-generation to 192.0.2.1:22",
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22",
            "restart 192.0.2.1:22",
        ];
        assert_eq!(deployment.remote_host.requests(), expectation);
    }

    #[test]
    fn an_older_running_image_starts_the_new_image_first() {
        let deployment = deployment_factory(None, declaration_factory());
        deployment
            .remote_host
            .mark_image_presence(ImagePresence::Staleness);

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        assert_eq!(
            deployment
                .remote_host
                .requests()
                .first()
                .map(String::as_str),
            Some("image /nix/store/a-image/memory.tar to 192.0.2.1:22")
        );
    }

    #[test]
    fn a_copy_of_a_directory_of_the_account_reaches_the_installation_after_the_preparation() {
        let deployment = deployment_factory(None, declaration_factory());
        let request = DeploymentRequest {
            copies: vec!["/home/owner/oro".to_owned()],
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        assert_eq!(
            requests
                .iter()
                .find(|request| request.starts_with("copy"))
                .map(String::as_str),
            Some("copy /home/owner/oro to 192.0.2.1:22")
        );
    }

    #[test]
    fn a_deployment_with_image_secrets_sends_them_before_the_start() {
        let deployment = deployment_factory(None, declaration_factory());
        let secret = SecretCopy {
            source: "/home/owner/host_key".to_owned(),
            target: "/etc/ssh/ssh_host_ed25519_key".to_owned(),
        };
        let request = DeploymentRequest {
            image_secrets: vec![secret],
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        assert_eq!(
            requests.get(1).map(String::as_str),
            Some("image secrets /etc/ssh/ssh_host_ed25519_key to 192.0.2.1:22")
        );
        assert_eq!(
            requests.get(2).map(String::as_str),
            Some("start /nix/store/a-image/memory.tar on 192.0.2.1:22")
        );
    }

    #[test]
    fn a_failed_installation_leaves_the_image_running_without_restart() {
        let deployment = deployment_factory(Some("installation"), declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        let expectation = Err(Error::RemoteHost {
            phase: "installation".to_owned(),
            description: "installation refused".to_owned(),
        });
        assert_eq!(outcome, expectation);
        let requests = deployment.remote_host.requests();
        assert_eq!(requests.len(), 5);
        assert!(
            !requests
                .iter()
                .any(|request| request.starts_with("restart"))
        );
    }

    #[test]
    fn an_image_that_never_answers_stops_before_the_preparation() {
        let deployment = deployment_factory(Some("session"), declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        let expectation = Err(Error::RemoteHost {
            phase: "image session".to_owned(),
            description: "session refused".to_owned(),
        });
        assert_eq!(outcome, expectation);
        assert_eq!(deployment.remote_host.requests().len(), 3);
    }

    #[test]
    fn no_deployment_sends_its_closure_to_the_image_before_the_installation_asks() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(Vec::new()));
        let requests = deployment.remote_host.requests();
        assert!(
            !requests
                .iter()
                .any(|request| request.starts_with("closure "))
        );
        let preparation = requests
            .iter()
            .position(|request| request.starts_with("preparation"));
        let installation = requests
            .iter()
            .position(|request| request.starts_with("installation"));
        assert!(preparation.is_some() && preparation < installation);
    }
}
