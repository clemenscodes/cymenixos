pub mod deployment_machine;
pub mod machine_artifacts;
pub mod parts;

use core::fmt;

use crate::Error;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CredentialAbsence;
use crate::port::package_store::ConfigurationOutput;
use crate::port::package_store::ConfigurationRequest;
use crate::port::package_store::PackageStore;
use crate::port::passphrase_source::PassphraseSource;
use crate::port::remote_host::ImagePresence;
use crate::port::remote_host::InstallationPassphrase;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::remote_host::RemoteInstallation;
use crate::port::secret_decryption::SecretDecryption;
use crate::port::storage::declaration_source::DeclarationSource;
use crate::remote_unlock::UnlockPorts;
use crate::remote_unlock::derived_key;
use crate::remote_unlock::try_answer_challenge;
use crate::storage::composition::StorageComposition;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::secret_placement::SecretPlacement;
use deployment_machine::DeploymentMachine;
use machine_artifacts::MachineArtifacts;
use parts::RemoteDeploymentParts;
use transition_core_storage_declaration::declaration::Declaration;
use transition_core_storage_declaration::enrollment::Enrollment;

const ATTRIBUTE_SEPARATOR: char = '#';
const IMAGE_FILE: &str = "memory.tar";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeploymentRequest {
    pub address: RemoteAddress,
    pub machine: DeploymentMachine,
    pub image_secrets: Vec<SecretPlacement>,
    pub key_file: Option<String>,
    pub passphrase_file: Option<String>,
    pub secrets: Vec<SecretPlacement>,
    pub copies: Vec<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AdmissionRequest {
    pub address: RemoteAddress,
    pub location: String,
    pub build_arguments: Vec<String>,
}

pub struct RemoteDeployment<C: StorageComposition> {
    remote_host: C::RemoteHost,
    package_store: C::PackageStore,
    declaration_source: C::DeclarationSource,
    card_reader: C::CardReader,
    passphrase_source: C::PassphraseSource,
    secret_decryption: C::SecretDecryption,
}

impl<C: StorageComposition> From<RemoteDeploymentParts<C>> for RemoteDeployment<C> {
    fn from(parts: RemoteDeploymentParts<C>) -> Self {
        let RemoteDeploymentParts {
            remote_host,
            package_store,
            declaration_source,
            card_reader,
            passphrase_source,
            secret_decryption,
        } = parts;
        Self {
            remote_host,
            package_store,
            declaration_source,
            card_reader,
            passphrase_source,
            secret_decryption,
        }
    }
}

fn remote_error(step: &str, description: &impl fmt::Display) -> Error {
    Error::RemoteHost {
        step: step.to_owned(),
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

fn try_check_location(location: &str) -> Result<(), Error> {
    if location.contains(ATTRIBUTE_SEPARATOR) {
        return Ok(());
    }
    let description =
        format!("{location} names no machine, such as {location}{ATTRIBUTE_SEPARATOR}oro");
    Err(remote_error("realisation", &description))
}

impl<C: StorageComposition> RemoteDeployment<C> {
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
                image: image.clone(),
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
        match enrollment.maybe_passphrase_source() {
            Some(encrypted_file) => self
                .secret_decryption
                .try_decrypt_secret(encrypted_file)
                .map_err(|error| remote_error("enrollment", &error)),
            None => self
                .passphrase_source
                .try_read_new_passphrase("Passphrase: ")
                .map_err(|error| remote_error("enrollment", &error)),
        }
    }

    fn try_derive_card_keys(
        &self,
        enrollment: &Enrollment,
        passphrase: &str,
        absence: CredentialAbsence,
    ) -> Result<String, Error> {
        let mut keys = Vec::new();
        for card in enrollment.cards() {
            let challenge = CardChallenge {
                relying_party: card.relying_party().to_owned(),
                salt: card.salt().to_owned(),
            };
            let gathering = CardGathering::Collection;
            let secrets = self
                .card_reader
                .try_read_secrets(&challenge, absence, gathering)
                .map_err(|error| remote_error("enrollment", &error))?;
            for secret in &secrets {
                let key = derived_key(passphrase, secret);
                if !keys.contains(&key) {
                    keys.push(key);
                }
            }
        }
        if keys.is_empty() {
            return Err(remote_error(
                "enrollment",
                &"no card answers the enrollment",
            ));
        }
        Ok(keys.join("\n"))
    }

    fn try_enroll_cards(&self, enrollment: &Enrollment) -> Result<String, Error> {
        let passphrase = self.try_read_enrollment_passphrase(enrollment)?;
        self.try_derive_card_keys(enrollment, &passphrase, CredentialAbsence::Creation)
    }

    fn try_choose_passphrase(
        &self,
        request: &DeploymentRequest,
        maybe_declaration: Option<&Declaration>,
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
        let text = self.try_enroll_cards(enrollment)?;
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
        host.try_start_image(address, image)
            .map_err(|error| remote_error("image start", &error))
    }

    pub fn try_admit(&self, request: &AdmissionRequest) -> Result<(), Error> {
        try_check_location(&request.location)?;
        let generation = self.try_realise_output(
            &request.location,
            &request.build_arguments,
            ConfigurationOutput::Generation,
        )?;
        let maybe_declaration = self.try_read_declaration(&generation)?;
        let Some(enrollment) = maybe_declaration.as_ref().and_then(declared_enrollment) else {
            let description = format!("the unlocking of {} enrolls no card", request.location);
            return Err(remote_error("admission", &description));
        };
        let passphrase = self.try_read_enrollment_passphrase(enrollment)?;
        let keys =
            self.try_derive_card_keys(enrollment, &passphrase, CredentialAbsence::Creation)?;
        self.remote_host
            .try_admit_keys(&request.address, &keys)
            .map_err(|error| remote_error("admission", &error))
    }

    pub fn try_deploy(&self, request: &DeploymentRequest) -> Result<(), Error> {
        let artifacts = self.try_realise_machine(&request.machine)?;
        let maybe_declaration = self.try_read_declaration(&artifacts.generation)?;
        let passphrase = self.try_choose_passphrase(request, maybe_declaration.as_ref())?;
        let card_unlock = matches!(passphrase, Some(InstallationPassphrase::Keys { .. }));
        let overwrites = maybe_declaration
            .as_ref()
            .map(declared_serials)
            .unwrap_or_default();
        let installation = RemoteInstallation {
            generation: artifacts.generation,
            closure: artifacts.closure,
            overwrites,
            key_file: request.key_file.clone(),
            passphrase,
            secrets: request.secrets.clone(),
            copies: Vec::new(),
        };
        let address = &request.address;
        let host = &self.remote_host;
        let image_presence = host
            .try_read_image_presence(address, &artifacts.image)
            .map_err(|error| remote_error("image presence", &error))?;
        match image_presence {
            ImagePresence::Presence => {}
            ImagePresence::Staleness | ImagePresence::Absence => {
                self.try_start_image(request, &artifacts.image)?;
            }
        }
        host.try_await_image(address)
            .map_err(|error| remote_error("image session", &error))?;
        host.try_send_closure(address, &installation.closure)
            .map_err(|error| remote_error("closure transfer", &error))?;
        let mut installation = installation;
        for directory in &request.copies {
            let source = host
                .try_send_copy(address, directory)
                .map_err(|error| remote_error("copy transfer", &error))?;
            installation.copies.push(SecretPlacement {
                source,
                target: directory.clone(),
            });
        }
        host.try_install(address, &installation)
            .map_err(|error| remote_error("installation", &error))?;
        host.try_restart(address)
            .map_err(|error| remote_error("restart", &error))?;
        if !card_unlock {
            return Ok(());
        }
        let challenge_text = host
            .try_await_endpoint(address)
            .map_err(|error| remote_error("endpoint", &error))?;
        let ports = UnlockPorts {
            remote_host: &self.remote_host,
            card_reader: &self.card_reader,
            passphrase_source: &self.passphrase_source,
        };
        try_answer_challenge(&ports, address, &challenge_text)?;
        host.try_open_shell(address)
            .map_err(|error| remote_error("shell", &error))
    }
}

#[cfg(test)]
mod tests {
    use core::cell::RefCell;
    use std::rc::Rc;

    use super::*;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::package_store::PackageStoreFixture;
    use crate::fixture::passphrase_source::PassphraseSourceFixture;
    use crate::fixture::remote_host::RemoteHostFixture;
    use crate::fixture::secret_decryption::SecretDecryptionFixture;
    use crate::fixture::storage::declaration_factory::declaration_factory;
    use crate::fixture::storage::declaration_factory::enrolled_declaration_factory;
    use crate::fixture::storage::journal::StorageJournal;
    use crate::fixture::storage::storage_fake::StorageFake;
    use crate::fixture::storage::storage_fake::StorageFakeParts;
    use crate::fixture::storage::world::StorageWorld;
    use transition_core_storage_declaration::enrollment::card::Card;
    use transition_core_storage_declaration::enrollment::card::parts::CardParts;
    use transition_core_storage_declaration::enrollment::parts::EnrollmentParts;
    use transition_core_storage_declaration::tool::Tool;

    const FLAKE: &str = "/home/owner/oro#oro";
    const SALT: &str = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";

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
        let card = Card::from(CardParts {
            relying_party: "oro".to_owned(),
            salt: SALT.to_owned(),
        });
        let enrollment = Enrollment::from(EnrollmentParts {
            cards: vec![card],
            passphrase_source: Some("/nix/store/a-passphrase.age".to_owned()),
            addition: Tool::from("/nix/store/a-luks-addition/bin/luks-addition"),
        });
        enrolled_declaration_factory(enrollment)
    }

    fn deployment_factory(
        failing_step: Option<&str>,
        declaration: Declaration,
    ) -> RemoteDeployment<CompositionFixture> {
        let remote_host = RemoteHostFixture::default();
        remote_host.set_challenge(&format!("oro {SALT}"));
        if let Some(step) = failing_step {
            remote_host.fail_at(step);
        }
        let mut package_store = PackageStoreFixture::default();
        package_store.insert_configuration(FLAKE, "/nix/store/a-generation");
        let declaration_source = StorageFake::from(StorageFakeParts {
            declaration,
            table: None,
            world: Rc::new(StorageWorld::default()),
            journal: Rc::new(RefCell::new(StorageJournal::default())),
        });
        RemoteDeployment::from(RemoteDeploymentParts {
            remote_host,
            package_store,
            declaration_source,
            card_reader: CardReaderFixture::with_secrets(&["first", "second"]),
            passphrase_source: PassphraseSourceFixture {
                passphrase: "typed-passphrase".to_owned(),
            },
            secret_decryption: SecretDecryptionFixture::with_secret("sealed-passphrase"),
        })
    }

    #[test]
    fn a_deployment_starts_the_image_installs_and_restarts_in_order() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(()));
        let expectation = vec![
            "image /nix/store/a-image/memory.tar to 192.0.2.1:22",
            "start /nix/store/a-image/memory.tar on 192.0.2.1:22",
            "session 192.0.2.1:22",
            "closure /nix/store/a-closure to 192.0.2.1:22",
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22",
            "restart 192.0.2.1:22",
        ];
        assert_eq!(deployment.remote_host.steps(), expectation);
    }

    #[test]
    fn a_deployment_of_a_flake_builds_the_generation_its_closure_and_its_image() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_deploy(&configured_request(FLAKE));

        assert_eq!(outcome, Ok(()));
        let steps = deployment.remote_host.steps();
        assert_eq!(
            steps.first().map(String::as_str),
            Some("image /nix/store/a-generation-memory/memory.tar to 192.0.2.1:22")
        );
        assert_eq!(
            steps.get(3).map(String::as_str),
            Some("closure /nix/store/a-generation-closure to 192.0.2.1:22")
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
        assert_eq!(deployment.remote_host.steps(), Vec::<String>::new());
    }

    #[test]
    fn a_machine_whose_unlocking_enrolls_cards_installs_with_the_key_of_every_card() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(()));
        let keys = format!(
            "{}\n{}",
            derived_key("sealed-passphrase", "first"),
            derived_key("sealed-passphrase", "second")
        );
        let installation = format!(
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22 with keys {keys}"
        );
        assert_eq!(deployment.remote_host.steps().get(4), Some(&installation));
        assert_eq!(
            deployment.card_reader.credentials(),
            vec!["oro where absent".to_owned()]
        );
        assert_eq!(
            deployment.card_reader.gatherings(),
            vec![CardGathering::Collection, CardGathering::Race]
        );
        assert_eq!(
            deployment.secret_decryption.files(),
            vec!["/nix/store/a-passphrase.age".to_owned()]
        );
    }

    fn admission_request(location: &str) -> AdmissionRequest {
        AdmissionRequest {
            address: RemoteAddress {
                host: "192.0.2.1".to_owned(),
                port: 22,
            },
            location: location.to_owned(),
            build_arguments: Vec::new(),
        }
    }

    #[test]
    fn an_admission_sends_the_key_of_every_plugged_card_to_the_running_machine() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_admit(&admission_request(FLAKE));

        assert_eq!(outcome, Ok(()));
        let keys = format!(
            "{}\n{}",
            derived_key("sealed-passphrase", "first"),
            derived_key("sealed-passphrase", "second")
        );
        assert_eq!(
            deployment.remote_host.steps(),
            vec![format!("admission {keys} on 192.0.2.1:22")]
        );
        assert_eq!(
            deployment.card_reader.credentials(),
            vec!["oro where absent".to_owned()]
        );
    }

    #[test]
    fn an_admission_of_a_machine_without_cards_sends_nothing() {
        let deployment = deployment_factory(None, declaration_factory());

        let outcome = deployment.try_admit(&admission_request(FLAKE));

        assert!(outcome.is_err());
        assert_eq!(deployment.remote_host.steps(), Vec::<String>::new());
    }

    #[test]
    fn a_deployment_of_a_machine_with_cards_unlocks_it_and_opens_a_shell_after_its_restart() {
        let deployment = deployment_factory(None, enrolled_declaration());

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(()));
        let steps = deployment.remote_host.steps();
        let tail: Vec<&str> = steps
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
    fn a_passphrase_file_of_the_person_replaces_the_enrollment() {
        let deployment = deployment_factory(None, enrolled_declaration());
        let request = DeploymentRequest {
            passphrase_file: Some("/home/owner/passphrase".to_owned()),
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(()));
        assert_eq!(deployment.card_reader.credentials(), Vec::<String>::new());
        assert_eq!(
            deployment.remote_host.steps().get(4).map(String::as_str),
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

        assert_eq!(outcome, Ok(()));
        let expectation = vec![
            "session 192.0.2.1:22",
            "closure /nix/store/a-closure to 192.0.2.1:22",
            "installation /nix/store/a-generation over S6B0NL0W000001 on 192.0.2.1:22",
            "restart 192.0.2.1:22",
        ];
        assert_eq!(deployment.remote_host.steps(), expectation);
    }

    #[test]
    fn an_older_running_image_starts_the_new_image_first() {
        let deployment = deployment_factory(None, declaration_factory());
        deployment
            .remote_host
            .mark_image_presence(ImagePresence::Staleness);

        let outcome = deployment.try_deploy(&realised_request());

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            deployment.remote_host.steps().first().map(String::as_str),
            Some("image /nix/store/a-image/memory.tar to 192.0.2.1:22")
        );
    }

    #[test]
    fn a_copy_of_a_directory_of_the_person_reaches_the_installation_after_the_closure() {
        let deployment = deployment_factory(None, declaration_factory());
        let request = DeploymentRequest {
            copies: vec!["/home/owner/oro".to_owned()],
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(()));
        let steps = deployment.remote_host.steps();
        assert_eq!(
            steps.get(4).map(String::as_str),
            Some("copy /home/owner/oro to 192.0.2.1:22")
        );
    }

    #[test]
    fn a_deployment_with_image_secrets_sends_them_before_the_start() {
        let deployment = deployment_factory(None, declaration_factory());
        let secret = SecretPlacement {
            source: "/home/owner/host_key".to_owned(),
            target: "/etc/ssh/ssh_host_ed25519_key".to_owned(),
        };
        let request = DeploymentRequest {
            image_secrets: vec![secret],
            ..realised_request()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(()));
        let steps = deployment.remote_host.steps();
        assert_eq!(
            steps.get(1).map(String::as_str),
            Some("image secrets /etc/ssh/ssh_host_ed25519_key to 192.0.2.1:22")
        );
        assert_eq!(
            steps.get(2).map(String::as_str),
            Some("start /nix/store/a-image/memory.tar on 192.0.2.1:22")
        );
    }

    #[test]
    fn a_failed_installation_leaves_the_image_running_without_restart() {
        let deployment = deployment_factory(Some("installation"), declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        let expectation = Err(Error::RemoteHost {
            step: "installation".to_owned(),
            description: "installation refused".to_owned(),
        });
        assert_eq!(outcome, expectation);
        let steps = deployment.remote_host.steps();
        assert_eq!(steps.len(), 5);
        assert!(!steps.iter().any(|step| step.starts_with("restart")));
    }

    #[test]
    fn an_image_that_never_answers_stops_before_the_closure() {
        let deployment = deployment_factory(Some("session"), declaration_factory());

        let outcome = deployment.try_deploy(&realised_request());

        let expectation = Err(Error::RemoteHost {
            step: "image session".to_owned(),
            description: "session refused".to_owned(),
        });
        assert_eq!(outcome, expectation);
        assert_eq!(deployment.remote_host.steps().len(), 3);
    }
}
