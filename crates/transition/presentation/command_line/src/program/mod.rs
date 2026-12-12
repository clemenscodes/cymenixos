use std::collections::BTreeMap;
use std::env;
use std::fs;
use std::io::Write as _;
use std::os::unix::fs::OpenOptionsExt as _;
use std::path::Path;
use std::process::ExitCode;

use domain_driven_design_core::command::SynchronousCommandHandler;
use domain_driven_design_core::query::SynchronousQueryHandler;
use transition_application::Error;

use transition_application::card_access::CardAccess;
use transition_application::card_access::parts::CardAccessParts;
use transition_application::card_roll::CardCoverage;
use transition_application::card_roll::NamedCard;
use transition_application::explanation::Explanation;
use transition_application::explanation::explanation_request::ExplanationRequest;
use transition_application::explanation::parts::ExplanationParts;
use transition_application::home_placement::HomePlacement;
use transition_application::home_placement::parts::HomePlacementParts;
use transition_application::home_transition::HomeTransition;
use transition_application::home_transition::parts::HomeTransitionParts;
use transition_application::key_admission::KeyAdmission;
use transition_application::key_admission::parts::KeyAdmissionParts;
use transition_application::machine_root::MachineRoot;
use transition_application::machine_update::MachineUpdate;
use transition_application::machine_update::UpdateRequest;
use transition_application::machine_update::parts::MachineUpdateParts;
use transition_application::network_wake::NetworkWake;
use transition_application::network_wake::WakeRequest;
use transition_application::network_wake::parts::NetworkWakeParts;
use transition_application::port::card_reader::CardChallenge;
use transition_application::port::card_reader::CardGathering;
use transition_application::port::card_reader::CredentialAbsence;
use transition_application::port::package_store::ConfigurationOutput;
use transition_application::port::package_store::ConfigurationRequest;
use transition_application::port::privilege_elevation::ElevatedSelection;
use transition_application::port::privilege_elevation::Privilege;
use transition_application::port::privilege_elevation::TransitionKind;
use transition_application::port::privilege_elevation::TransitionStatus;
use transition_application::port::remote_host::RemoteAddress;
use transition_application::remote_deployment::AdmissionRequest;
use transition_application::remote_deployment::DeploymentRequest;
use transition_application::remote_deployment::RemoteDeployment;
use transition_application::remote_deployment::RestartKind;
use transition_application::remote_deployment::deployment_machine::DeploymentMachine;
use transition_application::remote_deployment::parts::RemoteDeploymentParts;
use transition_application::remote_unlock::EnrollmentOutcome;
use transition_application::remote_unlock::RemoteUnlock;
use transition_application::remote_unlock::digest;
use transition_application::remote_unlock::parts::RemoteUnlockParts;
use transition_application::rights::Rights;
use transition_application::rights::parts::RightsParts;
use transition_application::secret_sealing::SealingRequest;
use transition_application::secret_sealing::SecretSealing;
use transition_application::secret_sealing::parts::SecretSealingParts;
use transition_application::storage::boot_code_request::BootCodeRequest;
use transition_application::storage::confirmation::Confirmation;
use transition_application::storage::deployment::Deployment;
use transition_application::storage::deployment::parts::DeploymentParts;
use transition_application::storage::inspection_request::InspectionRequest;
use transition_application::storage::installation_request::InstallationRequest;
use transition_application::storage::key_choice::KeyChoice;
use transition_application::storage::migration_request::MigrationRequest;
use transition_application::storage::storage_service::INSTALLATION_ROOT;
use transition_application::storage::storage_service::StorageService;
use transition_application::storage::storage_service::parts::StorageServiceParts;
use transition_application::storage::table_request::TableRequest;
use transition_application::transition::Transition;
use transition_application::transition::parts::TransitionParts;
use transition_core_permission::grant::Grant;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_plan::plan_verdict::PlanVerdict;
use transition_core_storage_plan::storage_plan::StoragePlan;

use crate::arguments::request::Request;
use crate::arguments::request::card_request::CardRequest;
use crate::arguments::request::deployment_arguments::DeploymentArguments;
use crate::arguments::request::enrollment_arguments::EnrollmentArguments;
use crate::arguments::request::explanation_arguments::ExplanationArguments;
use crate::arguments::request::generation_source::GenerationSource;
use crate::arguments::request::home_request::HomeRequest;
use crate::arguments::request::installation_arguments::InstallationArguments;
use crate::composition::Composition;
use crate::explanation_lines;
use transition_adapter_card_reader_libfido2::CardReader;
use transition_adapter_card_reader_libfido2::card_reach::CardReach;
use transition_adapter_card_reader_libfido2::parts::CardReaderParts;
use transition_adapter_passphrase_source_pinentry::PassphraseSource;
use transition_adapter_remote_host_ssh_client::RemoteHostParts;
use transition_adapter_secret_decryption_pkcs11::SecretDecryption;
use transition_adapter_secret_decryption_pkcs11::decryption_reach::DecryptionReach;
use transition_adapter_secret_decryption_pkcs11::parts::SecretDecryptionParts;
use transition_adapter_secret_decryption_pkcs11::token_place::TokenPlace;

pub struct Program {
    request: Request,
    transition: Transition<Composition>,
    rights: Rights<Composition>,
    home_placement: HomePlacement<Composition>,
    home_transition: HomeTransition<Composition>,
    storage: StorageService<Composition>,
    deployment: Deployment<Composition>,
    remote_deployment: RemoteDeployment<Composition>,
    network_wake: NetworkWake<Composition>,
    remote_unlock: RemoteUnlock<Composition>,
    secret_sealing: SecretSealing<Composition>,
    card_access: CardAccess<Composition>,
    key_admission: KeyAdmission<Composition>,
    machine_update: MachineUpdate<Composition>,
    explanation: Explanation<Composition>,
}

impl From<Request> for Program {
    fn from(request: Request) -> Self {
        let maybe_root_path = match &request {
            Request::Boot { root, .. } => root.clone(),
            Request::Activate { .. }
            | Request::Switch { .. }
            | Request::RollBack
            | Request::Next { .. }
            | Request::Place { .. }
            | Request::Home { .. }
            | Request::Rights { .. }
            | Request::Install { .. }
            | Request::Deploy(_)
            | Request::Explain(_)
            | Request::Wake { .. }
            | Request::Unlock { .. }
            | Request::Enroll(_)
            | Request::Admit { .. }
            | Request::Accept
            | Request::Card { .. }
            | Request::Seal { .. }
            | Request::Table { .. }
            | Request::Migrate { .. } => None,
        };
        let root = MachineRoot::from(maybe_root_path);
        let profile_root = root.clone();
        let plan_root = root.clone();
        let parts = TransitionParts {
            file_system: ().into(),
            record_reader: ().into(),
            state_store: ().into(),
            account_database: ().into(),
            profile_store: profile_root.into(),
            plan_runner: plan_root.into(),
            volume_growth: ().into(),
            root,
        };
        let transition = Transition::from(parts);
        let rights_parts = RightsParts {
            record_reader: ().into(),
            state_store: ().into(),
        };
        let rights = Rights::from(rights_parts);
        let home_placement_parts = HomePlacementParts {
            file_system: ().into(),
            record_reader: ().into(),
        };
        let home_placement = HomePlacement::from(home_placement_parts);
        let home_transition_parts = HomeTransitionParts {
            file_system: ().into(),
            package_store: ().into(),
            plan_runner: MachineRoot::Running.into(),
        };
        let home_transition = HomeTransition::from(home_transition_parts);
        let storage = storage_service();
        let deployment_parts = DeploymentParts {
            transition: running_transition(),
            storage: storage_service(),
        };
        let deployment = Deployment::from(deployment_parts);
        let remote_deployment = remote_deployment(&request);
        let network_wake = NetworkWake::from(NetworkWakeParts {
            wake_sender: ().into(),
            broadcast_source: ().into(),
        });
        let remote_unlock = remote_unlock(&request);
        let card_access = card_access(&request);
        let secret_sealing = SecretSealing::from(SecretSealingParts {
            passphrase_source: ().into(),
            secret_encryption: ().into(),
        });
        let key_admission = key_admission();
        let machine_update = MachineUpdate::from(MachineUpdateParts {
            package_store: ().into(),
            state_store: ().into(),
            generation_comparison: ().into(),
            privilege_elevation: ().into(),
        });
        let explanation = Explanation::from(ExplanationParts {
            state_store: ().into(),
            reference_source: ().into(),
        });
        Self {
            request,
            transition,
            rights,
            home_placement,
            home_transition,
            storage,
            deployment,
            remote_deployment,
            network_wake,
            remote_unlock,
            secret_sealing,
            card_access,
            key_admission,
            machine_update,
            explanation,
        }
    }
}

fn running_transition() -> Transition<Composition> {
    let root = MachineRoot::Running;
    let profile_root = root.clone();
    let plan_root = root.clone();
    let parts = TransitionParts {
        file_system: ().into(),
        record_reader: ().into(),
        state_store: ().into(),
        account_database: ().into(),
        profile_store: profile_root.into(),
        plan_runner: plan_root.into(),
        volume_growth: ().into(),
        root,
    };
    Transition::from(parts)
}

fn named_fingerprints(cards: &[NamedCard]) -> BTreeMap<String, String> {
    cards
        .iter()
        .map(|card| (card.name.clone(), card.fingerprint.clone()))
        .collect()
}

const fn card_coverage(partial_cards: bool) -> CardCoverage {
    if partial_cards {
        CardCoverage::Partial
    } else {
        CardCoverage::Every
    }
}

const fn restart_kind(cold_start: bool) -> RestartKind {
    if cold_start {
        RestartKind::Cold
    } else {
        RestartKind::Warm
    }
}

fn flake_work_copies(location: &str) -> Vec<String> {
    let directory = location.split_once('#').map_or(location, |(path, _)| path);
    let Ok(work_tree) = fs::canonicalize(directory) else {
        return Vec::new();
    };
    if !work_tree.join(".git").exists() {
        return Vec::new();
    }
    vec![work_tree.display().to_string()]
}

fn key_admission() -> KeyAdmission<Composition> {
    KeyAdmission::from(KeyAdmissionParts {
        state_store: ().into(),
        declaration_source: ().into(),
        layer_tool: ().into(),
    })
}

const PROGRAM_PATH: &str = "/proc/self/exe";

fn card_reader(request: &Request) -> CardReader<PassphraseSource> {
    let reach = match request {
        Request::Card { .. } => CardReach::Here,
        Request::Activate { .. }
        | Request::Boot { .. }
        | Request::Switch { .. }
        | Request::RollBack
        | Request::Next { .. }
        | Request::Place { .. }
        | Request::Home { .. }
        | Request::Rights { .. }
        | Request::Install { .. }
        | Request::Deploy(_)
        | Request::Explain(_)
        | Request::Wake { .. }
        | Request::Unlock { .. }
        | Request::Enroll(_)
        | Request::Admit { .. }
        | Request::Accept
        | Request::Seal { .. }
        | Request::Table { .. }
        | Request::Migrate { .. } => CardReach::Everywhere,
    };
    CardReader::from(CardReaderParts {
        reach,
        passphrase_source: ().into(),
    })
}

fn secret_decryption(request: &Request) -> SecretDecryption<PassphraseSource> {
    let reach = match request {
        Request::Card {
            request: CardRequest::Decryption {
                place: Some(place), ..
            },
        } => DecryptionReach::Place {
            place: TokenPlace::from(place.as_str()),
        },
        Request::Card { .. }
        | Request::Activate { .. }
        | Request::Boot { .. }
        | Request::Switch { .. }
        | Request::RollBack
        | Request::Next { .. }
        | Request::Place { .. }
        | Request::Home { .. }
        | Request::Rights { .. }
        | Request::Install { .. }
        | Request::Deploy(_)
        | Request::Explain(_)
        | Request::Wake { .. }
        | Request::Unlock { .. }
        | Request::Enroll(_)
        | Request::Admit { .. }
        | Request::Accept
        | Request::Seal { .. }
        | Request::Table { .. }
        | Request::Migrate { .. } => DecryptionReach::Race {
            program: PROGRAM_PATH.to_owned(),
        },
    };
    SecretDecryption::from(SecretDecryptionParts {
        reach,
        passphrase_source: ().into(),
    })
}

fn remote_unlock(request: &Request) -> RemoteUnlock<Composition> {
    RemoteUnlock::from(RemoteUnlockParts {
        remote_host: ().into(),
        card_reader: card_reader(request),
        passphrase_source: ().into(),
        secret_decryption: secret_decryption(request),
    })
}

fn card_access(request: &Request) -> CardAccess<Composition> {
    CardAccess::from(CardAccessParts {
        card_reader: card_reader(request),
        secret_decryption: secret_decryption(request),
    })
}

fn remote_deployment(request: &Request) -> RemoteDeployment<Composition> {
    let source_account = deployment_account(request);
    let remote_host_parts = RemoteHostParts { source_account };
    RemoteDeployment::from(RemoteDeploymentParts {
        remote_host: remote_host_parts.into(),
        package_store: ().into(),
        declaration_source: ().into(),
        card_reader: card_reader(request),
        passphrase_source: ().into(),
        secret_decryption: secret_decryption(request),
        reference_source: ().into(),
        wake_sender: ().into(),
        broadcast_source: ().into(),
        report_sink: ().into(),
    })
}

fn storage_service() -> StorageService<Composition> {
    let root = MachineRoot::Directory {
        path: INSTALLATION_ROOT.to_owned(),
    };
    let profile_root = root.clone();
    let plan_root = root.clone();
    let transition_parts = TransitionParts {
        file_system: ().into(),
        record_reader: ().into(),
        state_store: ().into(),
        account_database: ().into(),
        profile_store: profile_root.into(),
        plan_runner: plan_root.into(),
        volume_growth: ().into(),
        root,
    };
    let transition = Transition::from(transition_parts);
    let parts = StorageServiceParts {
        declaration_source: ().into(),
        disk_finder: ().into(),
        partition_table: ().into(),
        content_reader: ().into(),
        signature_eraser: ().into(),
        layer_tool: ().into(),
        consent_source: ().into(),
        key_store: ().into(),
        closure_store: ().into(),
        mount_table: ().into(),
        tree_placement: ().into(),
        report_sink: ().into(),
        transition,
    };
    StorageService::from(parts)
}

const STATE_PATH: &str = ".local/state/cymenixos";

const ABSENCE_STATUS: u8 = 4;
const CONTRADICTION_STATUS: u8 = 5;
const MIGRATION_STATUS: u8 = 7;
const ARGUMENT_STATUS: u8 = 2;

const BOOT_REQUIREMENT_STATUS: u8 = 3;

fn failure_code(error: &Error) -> ExitCode {
    match error {
        Error::CostExcess { .. } => ExitCode::from(BOOT_REQUIREMENT_STATUS),
        Error::StorageContradiction { .. } => ExitCode::from(CONTRADICTION_STATUS),
        Error::StorageMigrationPending => ExitCode::from(MIGRATION_STATUS),
        Error::StorageConfirmationAbsence => ExitCode::from(ARGUMENT_STATUS),
        Error::StoragePort { .. }
        | Error::StorageDeclaration { .. }
        | Error::StorageLock
        | Error::StorageKeyAbsence { .. }
        | Error::StorageKeyPersistence
        | Error::StorageShrinkageAbsence { .. }
        | Error::StorageVolumeAbsence { .. }
        | Error::StorageOccupation { .. }
        | Error::StorageDifference
        | Error::Record { .. }
        | Error::FileSystem { .. }
        | Error::State { .. }
        | Error::AccountDatabase { .. }
        | Error::Profile { .. }
        | Error::Plan { .. }
        | Error::AccountAllocation { .. }
        | Error::IdentifierAbsence { .. }
        | Error::PreviousGenerationAbsence
        | Error::GenerationAbsence { .. }
        | Error::FlavorAbsence { .. }
        | Error::EnvironmentAbsence
        | Error::EnvironmentSize { .. }
        | Error::PreviousHomeAbsence
        | Error::HomeAbsence { .. }
        | Error::PackageStore { .. }
        | Error::CurrentGenerationAbsence
        | Error::DefaultFlavorAbsence { .. }
        | Error::FlavorGenerationForm { .. }
        | Error::BootSpaceShortage { .. }
        | Error::VolumeGrowth { .. }
        | Error::RemoteHost { .. }
        | Error::Wake { .. }
        | Error::Unlock { .. }
        | Error::Card { .. }
        | Error::MachineUpdate { .. }
        | Error::Explanation { .. } => ExitCode::FAILURE,
    }
}

fn deployment_account(request: &Request) -> String {
    match request {
        Request::Deploy(arguments) => arguments.account.clone(),
        Request::Admit { account, .. } => account.clone(),
        Request::Activate { .. }
        | Request::Boot { .. }
        | Request::Switch { .. }
        | Request::RollBack
        | Request::Next { .. }
        | Request::Place { .. }
        | Request::Home { .. }
        | Request::Rights { .. }
        | Request::Install { .. }
        | Request::Explain(_)
        | Request::Wake { .. }
        | Request::Unlock { .. }
        | Request::Enroll(_)
        | Request::Accept
        | Request::Card { .. }
        | Request::Seal { .. }
        | Request::Table { .. }
        | Request::Migrate { .. } => "root".to_owned(),
    }
}

fn try_resolve_store_path(path: &str) -> Result<String, Error> {
    let store_path = fs::canonicalize(path).map_err(|source| Error::FileSystem {
        path: path.to_owned(),
        description: source.to_string(),
    })?;
    let store_path_text = store_path.display().to_string();
    Ok(store_path_text)
}

fn try_read_state_directory() -> Result<String, Error> {
    let home = env::var("HOME").map_err(|source| Error::FileSystem {
        path: "HOME".to_owned(),
        description: source.to_string(),
    })?;
    let state_directory = format!("{home}/{STATE_PATH}");
    Ok(state_directory)
}

fn try_resolve_generation(entry: &str) -> Result<String, Error> {
    let entry_path = Path::new(entry);
    let metadata = fs::metadata(entry_path).map_err(|source| Error::FileSystem {
        path: entry.to_owned(),
        description: source.to_string(),
    })?;
    let generation_path = if metadata.is_dir() {
        entry_path
    } else {
        entry_path.parent().unwrap_or(entry_path)
    };
    let generation = generation_path.display().to_string();
    Ok(generation)
}

impl Program {
    pub fn exit_code(&self) -> ExitCode {
        let outcome: Result<Vec<String>, Error> = match &self.request {
            Request::Activate { entry } => try_resolve_generation(entry).and_then(|generation| {
                self.transition
                    .try_activate(&generation)
                    .map(|()| vec![format!("activated {generation}")])
            }),
            Request::Boot { source, root } => {
                let root_directory = root.as_deref();
                return self.boot_exit_code(source, root_directory);
            }
            Request::Switch { source } => return self.switch_exit_code(source),
            Request::RollBack => self
                .transition
                .try_roll_back()
                .map(|_cost| vec!["rolled back".to_owned()]),
            Request::Next { flavor, generation } => {
                return self.next_exit_code(flavor, *generation);
            }
            Request::Place {
                home_generation,
                state_directory,
            } => self
                .home_placement
                .try_place_home(home_generation, state_directory)
                .map(|()| vec![format!("home placed {home_generation}")]),
            Request::Home { request } => self.try_transition_home(request),
            Request::Rights { account, resource } => {
                let account_name = account.as_deref();
                let resource_name = resource.as_deref();
                self.try_list_rights(account_name, resource_name)
            }
            Request::Install(arguments) => return self.installation_exit_code(arguments),
            Request::Deploy(arguments) => self.try_deploy(arguments),
            Request::Explain(arguments) => self.try_explain(arguments),
            Request::Unlock { host, port, .. } => self.try_unlock(host, *port),
            Request::Enroll(arguments) => self.try_enroll(arguments),
            Request::Admit {
                host,
                flake,
                port,
                partial_cards,
                ..
            } => self.try_admit(host, flake, *port, card_coverage(*partial_cards)),
            Request::Card { request } => return self.card_exit_code(request),
            Request::Accept => self
                .key_admission
                .try_admit()
                .map(|()| vec!["every key that arrived opens the disks".to_owned()]),
            Request::Seal {
                encrypted_file,
                recipients,
            } => self.try_seal(encrypted_file, recipients),
            Request::Wake {
                hardware_address,
                broadcast,
            } => {
                let request = WakeRequest {
                    hardware_address: hardware_address.clone(),
                    broadcast: broadcast.clone(),
                };
                self.network_wake.try_wake(&request).map(|broadcasts| {
                    let networks = broadcasts.join(", ");
                    vec![format!(
                        "wake sent to {hardware_address} through {networks}"
                    )]
                })
            }
            Request::Table { description, disk } => {
                let request = TableRequest {
                    description: description.clone(),
                    disk: disk.clone(),
                };
                self.storage
                    .dispatch_command(request)
                    .map(|()| vec![format!("table written onto {disk}")])
            }
            Request::Migrate {
                generation,
                plan,
                confirmation,
                key_file,
                passphrase_file,
            } => {
                let key_choice = KeyChoice {
                    key_file: key_file.clone(),
                    passphrase_file: passphrase_file.clone(),
                };
                return self.migration_exit_code(generation, *plan, *confirmation, key_choice);
            }
        };
        outcome_exit_code(outcome)
    }

    fn boot_exit_code(&self, source: &GenerationSource, root: Option<&str>) -> ExitCode {
        let GenerationSource {
            generation,
            flake,
            build_arguments,
        } = source;
        let Some(generation_path) = generation else {
            let location = flake.as_deref();
            return self.update_exit_code(location, build_arguments, TransitionKind::Boot);
        };
        let outcome = try_resolve_store_path(generation_path).and_then(|store_generation| {
            if root.is_some() {
                self.transition.try_boot(&store_generation)?;
            } else {
                self.try_renew_boot_code(&store_generation)?;
                self.deployment.try_boot(&store_generation)?;
            }
            Ok(vec![format!("next boot {store_generation}")])
        });
        outcome_exit_code(outcome)
    }

    fn switch_exit_code(&self, source: &GenerationSource) -> ExitCode {
        let GenerationSource {
            generation,
            flake,
            build_arguments,
        } = source;
        let Some(generation_path) = generation else {
            let location = flake.as_deref();
            return self.update_exit_code(location, build_arguments, TransitionKind::Switch);
        };
        let outcome = try_resolve_store_path(generation_path).and_then(|store_generation| {
            self.try_renew_boot_code(&store_generation)?;
            self.transition.try_switch(&store_generation)?;
            Ok(vec![format!("switched to {store_generation}")])
        });
        outcome_exit_code(outcome)
    }

    fn try_renew_boot_code(&self, store_generation: &str) -> Result<(), Error> {
        let request = BootCodeRequest {
            generation: store_generation.to_owned(),
        };
        self.storage.dispatch_command(request)
    }
}

fn outcome_exit_code(outcome: Result<Vec<String>, Error>) -> ExitCode {
    match outcome {
        Ok(lines) => {
            for line in lines {
                writeln!(std::io::stdout(), "cymenixos: {line}").ok();
            }
            ExitCode::SUCCESS
        }
        Err(error) => failure_exit_code(&error),
    }
}

fn plan_exit_code(plan: &StoragePlan) -> ExitCode {
    match plan.verdict() {
        PlanVerdict::Agreement => ExitCode::SUCCESS,
        PlanVerdict::Change => ExitCode::from(ABSENCE_STATUS),
        PlanVerdict::Migration => ExitCode::from(MIGRATION_STATUS),
        PlanVerdict::Contradiction => ExitCode::from(CONTRADICTION_STATUS),
        PlanVerdict::Lock => ExitCode::FAILURE,
    }
}

fn failure_exit_code(error: &Error) -> ExitCode {
    writeln!(std::io::stderr(), "error: cymenixos: {error}").ok();
    failure_code(error)
}

impl Program {
    fn next_exit_code(&self, flavor: &str, ordinal: Option<usize>) -> ExitCode {
        let privilege = match self.machine_update.try_read_privilege() {
            Ok(privilege) => privilege,
            Err(error) => return failure_exit_code(&error),
        };
        match privilege {
            Privilege::Root => {
                let outcome = self
                    .transition
                    .try_select_next(flavor, ordinal)
                    .map(|path| vec![format!("next boot {path}")]);
                outcome_exit_code(outcome)
            }
            Privilege::Person => {
                let selection = ElevatedSelection {
                    flavor: flavor.to_owned(),
                    ordinal,
                };
                match self.machine_update.try_elevate_selection(&selection) {
                    Ok(TransitionStatus::Success) => ExitCode::SUCCESS,
                    Ok(TransitionStatus::Refusal { status }) => ExitCode::from(status),
                    Err(error) => failure_exit_code(&error),
                }
            }
        }
    }

    fn update_exit_code(
        &self,
        location: Option<&str>,
        build_arguments: &[String],
        transition_kind: TransitionKind,
    ) -> ExitCode {
        let request = UpdateRequest {
            configuration: ConfigurationRequest {
                location: location.map(str::to_owned),
                build_arguments: build_arguments.to_vec(),
                output: ConfigurationOutput::Generation,
            },
            transition_kind,
        };
        match self.machine_update.try_update_machine(&request) {
            Ok(TransitionStatus::Success) => ExitCode::SUCCESS,
            Ok(TransitionStatus::Refusal { status }) => ExitCode::from(status),
            Err(error) => failure_exit_code(&error),
        }
    }

    fn installation_exit_code(&self, arguments: &InstallationArguments) -> ExitCode {
        let InstallationArguments {
            generation,
            plan,
            overwrites,
            key_file,
            passphrase_file,
            closure,
            secrets,
            copies,
        } = arguments;
        let key_choice = KeyChoice {
            key_file: key_file.clone(),
            passphrase_file: passphrase_file.clone(),
        };
        let consents: Vec<Serial> = overwrites
            .iter()
            .map(|serial| Serial::from(serial.as_str()))
            .collect();
        let store_generation = match try_resolve_store_path(generation) {
            Ok(store_generation) => store_generation,
            Err(error) => return failure_exit_code(&error),
        };
        if *plan {
            let request = InspectionRequest {
                generation: store_generation,
                key_choice,
                consents,
            };
            return match self.storage.resolve_query(request) {
                Ok(storage_plan) => plan_exit_code(&storage_plan),
                Err(error) => failure_exit_code(&error),
            };
        }
        let request = InstallationRequest {
            generation: store_generation.clone(),
            key_choice,
            closure_directory: closure.clone(),
            consents,
            secrets: secrets.clone(),
            copies: copies.clone(),
        };
        match self.storage.dispatch_command(request) {
            Ok(_) => {
                writeln!(std::io::stdout(), "cymenixos: installed {store_generation}").ok();
                ExitCode::SUCCESS
            }
            Err(error) => failure_exit_code(&error),
        }
    }

    fn migration_exit_code(
        &self,
        generation: &str,
        plan: bool,
        confirmation: bool,
        key_choice: KeyChoice,
    ) -> ExitCode {
        let store_generation = match try_resolve_store_path(generation) {
            Ok(store_generation) => store_generation,
            Err(error) => return failure_exit_code(&error),
        };
        if plan {
            let request = InspectionRequest {
                generation: store_generation,
                key_choice,
                consents: Vec::new(),
            };
            return match self.storage.resolve_query(request) {
                Ok(storage_plan) => plan_exit_code(&storage_plan),
                Err(error) => failure_exit_code(&error),
            };
        }
        let confirmation_kind = if confirmation {
            Confirmation::Given
        } else {
            Confirmation::Request
        };
        let request = MigrationRequest {
            generation: store_generation,
            key_choice,
            confirmation: confirmation_kind,
        };
        match self.storage.dispatch_command(request) {
            Ok(storage_plan) => {
                if storage_plan.verdict() == PlanVerdict::Agreement {
                    writeln!(std::io::stdout(), "cymenixos: migrated").ok();
                }
                plan_exit_code(&storage_plan)
            }
            Err(error) => failure_exit_code(&error),
        }
    }

    fn try_transition_home(&self, request: &HomeRequest) -> Result<Vec<String>, Error> {
        let state_directory = try_read_state_directory()?;
        match request {
            HomeRequest::Activate { home_generation } => {
                let store_generation = try_resolve_store_path(home_generation)?;
                self.home_transition
                    .try_activate_home(&store_generation, &state_directory)
                    .map(|generation| vec![format!("home activated {generation}")])
            }
            HomeRequest::Switch { store_path } => self
                .home_transition
                .try_switch_home(store_path, &state_directory)
                .map(|generation| vec![format!("home switched to {generation}")]),
            HomeRequest::RollBack => self
                .home_transition
                .try_roll_back_home(&state_directory)
                .map(|generation| vec![format!("home rolled back to {generation}")]),
        }
    }

    fn try_admit(
        &self,
        host: &str,
        flake: &str,
        port: u16,
        card_coverage: CardCoverage,
    ) -> Result<Vec<String>, Error> {
        let request = AdmissionRequest {
            address: RemoteAddress {
                host: host.to_owned(),
                port,
            },
            location: flake.to_owned(),
            build_arguments: Vec::new(),
            card_coverage,
        };
        self.remote_deployment
            .try_admit(&request)
            .map(|()| vec![format!("every plugged card opens the disks of {host}")])
    }

    fn card_exit_code(&self, request: &CardRequest) -> ExitCode {
        match request {
            CardRequest::Secret {
                relying_party,
                salt,
                creation,
                collection,
            } => {
                let challenge = CardChallenge {
                    relying_party: relying_party.clone(),
                    salt: salt.clone(),
                };
                let absence = if *creation {
                    CredentialAbsence::Creation
                } else {
                    CredentialAbsence::Omission
                };
                let gathering = if *collection {
                    CardGathering::Collection
                } else {
                    CardGathering::Race
                };
                let outcome = self
                    .card_access
                    .try_read_secrets(&challenge, absence, gathering)
                    .map(|secrets| {
                        secrets
                            .iter()
                            .map(|secret| format!("secret {secret}"))
                            .collect()
                    });
                outcome_exit_code(outcome)
            }
            CardRequest::Credential { relying_party } => {
                let outcome = self
                    .card_access
                    .try_make_credential(relying_party)
                    .map(|()| vec![format!("credential of {relying_party} made")]);
                outcome_exit_code(outcome)
            }
            CardRequest::Decryption { encrypted_file, .. } => {
                let secret = match self.card_access.try_decrypt_secret(encrypted_file) {
                    Ok(secret) => secret,
                    Err(error) => return failure_exit_code(&error),
                };
                match std::io::stdout().write_all(secret.as_bytes()) {
                    Ok(()) => ExitCode::SUCCESS,
                    Err(error) => {
                        let description = format!("standard output: {error}");
                        failure_exit_code(&Error::Card { description })
                    }
                }
            }
        }
    }

    fn try_seal(&self, encrypted_file: &str, recipients: &[String]) -> Result<Vec<String>, Error> {
        let request = SealingRequest {
            encrypted_file: encrypted_file.to_owned(),
            recipients: recipients.to_vec(),
        };
        self.secret_sealing
            .try_seal(&request)
            .map(|()| vec![format!("passphrase sealed into {encrypted_file}")])
    }

    fn try_unlock(&self, host: &str, port: u16) -> Result<Vec<String>, Error> {
        let address = RemoteAddress {
            host: host.to_owned(),
            port,
        };
        self.remote_unlock
            .try_unlock(&address)
            .map(|()| vec![format!("unlock sent to {host}")])
    }

    fn try_enroll(&self, arguments: &EnrollmentArguments) -> Result<Vec<String>, Error> {
        let EnrollmentArguments {
            salt,
            relying_party,
            output,
            encrypted_passphrase,
            cards,
            partial_cards,
            firmware_image,
        } = arguments;
        let maybe_firmware_digest = match firmware_image {
            Some(image) => {
                let content = fs::read(image).map_err(|error| Error::Unlock {
                    description: format!("{image}: {error}"),
                })?;
                Some(digest::digest_text(&content))
            }
            None => None,
        };
        let challenge = CardChallenge {
            relying_party: relying_party.clone(),
            salt: salt.clone(),
        };
        let EnrollmentOutcome { keys, notes } = self.remote_unlock.try_enroll(
            &challenge,
            encrypted_passphrase.as_deref(),
            &named_fingerprints(cards),
            card_coverage(*partial_cards),
            maybe_firmware_digest.as_deref(),
        )?;
        let key_count = keys.len();
        let key_text = keys.join("\n");
        let mut file = fs::OpenOptions::new()
            .write(true)
            .create_new(true)
            .mode(0o600)
            .open(output)
            .map_err(|error| Error::Unlock {
                description: format!("{output}: {error}"),
            })?;
        file.write_all(key_text.as_bytes())
            .map_err(|error| Error::Unlock {
                description: format!("{output}: {error}"),
            })?;
        let mut lines = notes;
        lines.push(format!(
            "keys of {key_count} cards written to {output}, one per line"
        ));
        Ok(lines)
    }

    fn try_explain(&self, arguments: &ExplanationArguments) -> Result<Vec<String>, Error> {
        let ExplanationArguments {
            key,
            adapter,
            generation,
        } = arguments;
        let request = ExplanationRequest {
            generation: generation.clone(),
            key: key.clone(),
            adapter: adapter.clone(),
        };
        let outcome = self.explanation.try_explain(&request)?;
        Ok(explanation_lines::describe(&outcome))
    }

    fn try_deploy(&self, arguments: &DeploymentArguments) -> Result<Vec<String>, Error> {
        let DeploymentArguments {
            host,
            generation,
            flake,
            image,
            image_secrets,
            closure,
            port,
            key_file,
            passphrase_file,
            secrets,
            partial_cards,
            cold_start,
            ..
        } = arguments;
        let machine = if let Some(location) = flake {
            DeploymentMachine::Configuration {
                location: location.clone(),
                build_arguments: Vec::new(),
            }
        } else if let Some(generation) = generation
            && let Some(image) = image
            && let Some(closure) = closure
        {
            DeploymentMachine::Realisation {
                generation: generation.clone(),
                image: image.clone(),
                closure: closure.clone(),
            }
        } else {
            return Err(Error::RemoteHost {
                step: "arguments".to_owned(),
                description: "a deployment names a generation with --image and --closure, \
                              or a machine with --flake"
                    .to_owned(),
            });
        };
        let machine_text = match &machine {
            DeploymentMachine::Realisation { generation, .. } => generation.clone(),
            DeploymentMachine::Configuration { location, .. } => location.clone(),
        };
        let request = DeploymentRequest {
            address: RemoteAddress {
                host: host.clone(),
                port: *port,
            },
            machine,
            image_secrets: image_secrets.clone(),
            key_file: key_file.clone(),
            passphrase_file: passphrase_file.clone(),
            secrets: secrets.clone(),
            copies: flake.as_deref().map(flake_work_copies).unwrap_or_default(),
            card_coverage: card_coverage(*partial_cards),
            restart_kind: restart_kind(*cold_start),
        };
        self.remote_deployment
            .try_deploy(&request)
            .map(|()| vec![format!("deployed {machine_text} onto {host}")])
    }

    fn try_list_rights(
        &self,
        account_name: Option<&str>,
        resource_name: Option<&str>,
    ) -> Result<Vec<String>, Error> {
        let mut lines = Vec::new();
        if let Some(name) = account_name {
            let grants = self.rights.try_list_account_grants(name)?;
            let subject = format!("account {name}");
            let section = compose_rights_section(&subject, &grants);
            lines.extend(section);
        }
        if let Some(name) = resource_name {
            let grants = self.rights.try_list_resource_grants(name)?;
            let subject = format!("resource {name}");
            let section = compose_rights_section(&subject, &grants);
            lines.extend(section);
        }
        Ok(lines)
    }
}

fn compose_rights_section(subject: &str, grants: &[Grant]) -> Vec<String> {
    if grants.is_empty() {
        return vec![format!("{subject}: no grants")];
    }
    grants.iter().map(Grant::to_string).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_permission::grant::parts::GrantParts;
    use transition_core_permission::principal::Principal;

    #[test]
    fn a_section_of_rights_names_every_grant_on_a_line() {
        let parts = GrantParts {
            principal: Principal::Account {
                name: "alice".to_owned(),
            },
            resource_name: "kvm".to_owned(),
            kind_name: "kvm".to_owned(),
            action_names: vec!["use".to_owned()],
            condition_description: None,
            role_name: None,
            mechanism_names: vec!["device_group".to_owned()],
        };
        let grants = vec![Grant::from(parts)];

        let section = compose_rights_section("resource kvm", &grants);

        assert_eq!(
            section,
            vec!["account alice: kvm.use, own grant, by device_group".to_owned()]
        );
    }

    #[test]
    fn a_section_without_grants_names_its_subject_without_grants() {
        let grants = Vec::new();

        let section = compose_rights_section("account bob", &grants);

        assert_eq!(section, vec!["account bob: no grants".to_owned()]);
    }
}
