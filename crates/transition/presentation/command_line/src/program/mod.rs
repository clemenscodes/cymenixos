use std::collections::BTreeMap;
use std::env;
use std::fs;
use std::io::Read as _;
use std::io::Write as _;
use std::os::unix::fs::OpenOptionsExt as _;
use std::path::Path;
use std::process::ExitCode;

use domain_driven_design_core::command::SynchronousCommandHandler;
use domain_driven_design_core::query::SynchronousQueryHandler;
use transition_application::Error;

use transition_application::card::access::CardAccess;
use transition_application::card::access::parts::CardAccessParts;
use transition_application::card::access::resealing_request::ResealingRequest;
use transition_application::card::access::sealing_challenge::SealingChallenge;
use transition_application::card::roll::CardCoverage;
use transition_application::card::roll::NamedCard;
use transition_application::explanation::Explanation;
use transition_application::explanation::explanation_request::ExplanationRequest;
use transition_application::explanation::parts::ExplanationParts;
use transition_application::home::placement::HomePlacement;
use transition_application::home::placement::parts::HomePlacementParts;
use transition_application::home::transition::HomeTransition;
use transition_application::home::transition::parts::HomeTransitionParts;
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
use transition_application::port::secret::extraction::extraction_request::ExtractionRequest;
use transition_application::remote_deployment::AdmissionRequest;
use transition_application::remote_deployment::DeploymentRequest;
use transition_application::remote_deployment::RemoteDeployment;
use transition_application::remote_deployment::RestartKind;
use transition_application::remote_deployment::deployment_machine::DeploymentMachine;
use transition_application::remote_deployment::parts::RemoteDeploymentParts;
use transition_application::remote_switch::RemoteSwitch;
use transition_application::remote_switch::parts::RemoteSwitchParts;
use transition_application::remote_unlock::EnrollmentOutcome;
use transition_application::remote_unlock::RemoteUnlock;
use transition_application::remote_unlock::digest;
use transition_application::remote_unlock::parts::RemoteUnlockParts;
use transition_application::rights::Rights;
use transition_application::rights::parts::RightsParts;
use transition_application::secret::division::SecretDivision;
use transition_application::secret::division::division_request::DivisionRequest;
use transition_application::secret::division::kind_file::KindFile;
use transition_application::secret::division::parts::SecretDivisionParts;
use transition_application::secret::retrieval::SecretRetrieval;
use transition_application::secret::retrieval::parts::SecretRetrievalParts;
use transition_application::secret::sealing::SealingRequest;
use transition_application::secret::sealing::SecretSealing;
use transition_application::secret::sealing::named_secret::NamedSecret;
use transition_application::secret::sealing::parts::SecretSealingParts;
use transition_application::secret::sealing::splitting_request::SplittingRequest;
use transition_application::storage::boot_code_request::BootCodeRequest;
use transition_application::storage::closure_source::ClosureSource;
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
use transition_core_storage_declaration::enrollment::passphrase_secret::PassphraseSecret;
use transition_core_storage_declaration::enrollment::passphrase_secret::parts::PassphraseSecretParts;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_declaration::tool::Tool;
use transition_core_storage_report::report_verdict::ReportVerdict;
use transition_core_storage_report::storage_report::StorageReport;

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
use crate::report_lines::activation_line;
use crate::report_lines::boot_line;
use crate::report_lines::home_activation_line;
use crate::report_lines::home_return_line;
use crate::report_lines::home_switch_line;
use crate::report_lines::installation_line;
use crate::report_lines::machine_generation;
use crate::report_lines::selection_line;
use crate::report_lines::switch_line;
use transition_adapter_card_notice_pinentry::CardNotice;
use transition_adapter_card_reader_libfido2::CardReader;
use transition_adapter_card_reader_libfido2::card_reach::CardReach;
use transition_adapter_card_reader_libfido2::parts::CardReaderParts;
use transition_adapter_remote_host_ssh_client::RemoteHostParts;
use transition_adapter_secret_decryption_pkcs11::SecretDecryption;
use transition_adapter_secret_decryption_pkcs11::decryption_reach::DecryptionReach;
use transition_adapter_secret_decryption_pkcs11::parts::SecretDecryptionParts;
use transition_adapter_secret_decryption_pkcs11::recipient_lines;
use transition_adapter_secret_decryption_pkcs11::token_place::TokenPlace;
use transition_adapter_secret_decryption_pkcs11::worker_text;
use transition_adapter_source_passphrase_pinentry::PassphraseSource;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::secret::decryption::decryption_request::DecryptionRequest;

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
    remote_switch: RemoteSwitch<Composition>,
    secret_sealing: SecretSealing<Composition>,
    secret_division: SecretDivision<Composition>,
    secret_retrieval: SecretRetrieval<Composition>,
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
            | Request::Split { .. }
            | Request::Extract { .. }
            | Request::Table { .. }
            | Request::Migrate { .. } => None,
        };
        let root = MachineRoot::from(maybe_root_path);
        let profile_root = root.clone();
        let program_root = root.clone();
        let parts = TransitionParts {
            file_system: ().into(),
            record_reader: ().into(),
            state_store: ().into(),
            account_database: ().into(),
            profile_store: profile_root.into(),
            program_runner: program_root.into(),
            volume_growth: ().into(),
            package_store: ().into(),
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
            program_runner: MachineRoot::Running.into(),
        };
        let home_transition = HomeTransition::from(home_transition_parts);
        let storage = storage_service(&request_closure_source(&request));
        let deployment_parts = DeploymentParts {
            transition: running_transition(),
            storage: storage_service(&ClosureSource::Store),
        };
        let deployment = Deployment::from(deployment_parts);
        let remote_deployment = remote_deployment(&request);
        let network_wake = NetworkWake::from(NetworkWakeParts {
            wake_sender: ().into(),
            broadcast_source: ().into(),
        });
        let remote_unlock = remote_unlock(&request);
        let remote_switch = remote_switch(&request);
        let card_access = card_access(&request);
        let secret_sealing = secret_sealing();
        let secret_division = secret_division(&request);
        let secret_retrieval = secret_retrieval();
        let key_admission = key_admission();
        let machine_update = machine_update();
        let explanation = explanation();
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
            remote_switch,
            secret_sealing,
            secret_division,
            secret_retrieval,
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
    let program_root = root.clone();
    let parts = TransitionParts {
        file_system: ().into(),
        record_reader: ().into(),
        state_store: ().into(),
        account_database: ().into(),
        profile_store: profile_root.into(),
        program_runner: program_root.into(),
        volume_growth: ().into(),
        package_store: ().into(),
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

fn secret_sealing() -> SecretSealing<Composition> {
    SecretSealing::from(SecretSealingParts {
        passphrase_source: ().into(),
        secret_encryption: ().into(),
    })
}

fn machine_update() -> MachineUpdate<Composition> {
    MachineUpdate::from(MachineUpdateParts {
        package_store: ().into(),
        state_store: ().into(),
        generation_comparison: ().into(),
        privilege_elevation: ().into(),
    })
}

fn explanation() -> Explanation<Composition> {
    Explanation::from(ExplanationParts {
        state_store: ().into(),
        reference_source: ().into(),
    })
}

fn secret_division(request: &Request) -> SecretDivision<Composition> {
    SecretDivision::from(SecretDivisionParts {
        secret_decryption: secret_decryption(request),
        secret_encryption: ().into(),
        file_system: ().into(),
    })
}

fn secret_retrieval() -> SecretRetrieval<Composition> {
    SecretRetrieval::from(SecretRetrievalParts {
        secret_extraction: ().into(),
    })
}

fn key_admission() -> KeyAdmission<Composition> {
    KeyAdmission::from(KeyAdmissionParts {
        state_store: ().into(),
        declaration_source: ().into(),
        layer_tool: ().into(),
    })
}

const PROGRAM_PATH: &str = "/proc/self/exe";

fn card_reader(request: &Request) -> CardReader<PassphraseSource, CardNotice> {
    let reach = match request {
        Request::Card {
            request:
                CardRequest::Secret { .. }
                | CardRequest::Credential { .. }
                | CardRequest::Decryption { .. }
                | CardRequest::Split { .. }
                | CardRequest::Recipients { .. }
                | CardRequest::Reseal { .. }
                | CardRequest::Identity,
        } => CardReach::Here,
        Request::Card {
            request: CardRequest::Sealing { .. },
        }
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
        | Request::Split { .. }
        | Request::Extract { .. }
        | Request::Table { .. }
        | Request::Migrate { .. } => CardReach::Everywhere,
    };
    CardReader::from(CardReaderParts {
        reach,
        passphrase_source: ().into(),
        card_notice: ().into(),
    })
}

fn passphrase_secret(
    maybe_source: Option<&str>,
    maybe_name: Option<&str>,
    maybe_decryption: Option<&str>,
) -> Option<PassphraseSecret> {
    let (Some(source), Some(name), Some(decryption)) = (maybe_source, maybe_name, maybe_decryption)
    else {
        return None;
    };
    Some(PassphraseSecret::from(PassphraseSecretParts {
        source: source.to_owned(),
        name: name.to_owned(),
        decryption: Tool::from(decryption),
    }))
}

fn decryption_reach(request: &Request) -> DecryptionReach {
    match request {
        Request::Card {
            request:
                CardRequest::Decryption {
                    identity: Some(identity_file),
                    ..
                },
        } => DecryptionReach::Identity {
            identity_file: identity_file.clone(),
        },
        Request::Card {
            request:
                CardRequest::Decryption {
                    place: Some(place), ..
                }
                | CardRequest::Recipients { place: Some(place) },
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
        | Request::Split { .. }
        | Request::Extract { .. }
        | Request::Table { .. }
        | Request::Migrate { .. } => DecryptionReach::Race {
            program: PROGRAM_PATH.to_owned(),
        },
    }
}

fn secret_decryption(request: &Request) -> SecretDecryption<PassphraseSource, CardNotice> {
    let reach = decryption_reach(request);
    SecretDecryption::from(SecretDecryptionParts {
        reach,
        passphrase_source: ().into(),
        card_notice: ().into(),
    })
}

fn remote_unlock(request: &Request) -> RemoteUnlock<Composition> {
    RemoteUnlock::from(RemoteUnlockParts {
        remote_host: ().into(),
        card_reader: card_reader(request),
        passphrase_source: ().into(),
        program_runner: MachineRoot::Running.into(),
    })
}

fn remote_switch(request: &Request) -> RemoteSwitch<Composition> {
    let source_account = deployment_account(request);
    let remote_host_parts = RemoteHostParts { source_account };
    RemoteSwitch::from(RemoteSwitchParts {
        remote_host: remote_host_parts.into(),
    })
}

fn card_access(request: &Request) -> CardAccess<Composition> {
    CardAccess::from(CardAccessParts {
        card_reader: card_reader(request),
        program_runner: MachineRoot::Running.into(),
        secret_decryption: secret_decryption(request),
        secret_encryption: ().into(),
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
        secret_encryption: ().into(),
        program_runner: MachineRoot::Running.into(),
        reference_source: ().into(),
        wake_sender: ().into(),
        broadcast_source: ().into(),
        report_sink: ().into(),
        record_reader: ().into(),
    })
}

fn installation_transition() -> Transition<Composition> {
    let root = MachineRoot::Directory {
        path: INSTALLATION_ROOT.to_owned(),
    };
    let profile_root = root.clone();
    let program_root = root.clone();
    let transition_parts = TransitionParts {
        file_system: ().into(),
        record_reader: ().into(),
        state_store: ().into(),
        account_database: ().into(),
        profile_store: profile_root.into(),
        program_runner: program_root.into(),
        volume_growth: ().into(),
        package_store: ().into(),
        root,
    };
    Transition::from(transition_parts)
}

fn account_name() -> String {
    ["USER", "LOGNAME"]
        .iter()
        .find_map(|variable| env::var(variable).ok().filter(|name| !name.is_empty()))
        .or_else(|| {
            env::var("HOME").ok().and_then(|home| {
                Path::new(&home)
                    .file_name()
                    .map(|name| name.to_string_lossy().into_owned())
            })
        })
        .unwrap_or_else(|| "the account".to_owned())
}

fn storage_service(closure_source: &ClosureSource) -> StorageService<Composition> {
    let transition = installation_transition();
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
        closure_supply: closure_source.into(),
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

fn error_code(error: &Error) -> ExitCode {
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
        | Error::Program { .. }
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
        | Error::Secret { .. }
        | Error::MachineUpdate { .. }
        | Error::Explanation { .. } => ExitCode::FAILURE,
    }
}

fn deployment_account(request: &Request) -> String {
    match request {
        Request::Deploy(arguments) => arguments.account.clone(),
        Request::Admit { account, .. } => account.clone(),
        Request::Switch { account, .. } => account.clone().unwrap_or_else(account_name),
        Request::Activate { .. }
        | Request::Boot { .. }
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
        | Request::Split { .. }
        | Request::Extract { .. }
        | Request::Table { .. }
        | Request::Migrate { .. } => "root".to_owned(),
    }
}

fn closure_source(
    closure_socket: Option<&String>,
    closure_network: Option<&String>,
) -> ClosureSource {
    if let Some(path) = closure_socket {
        return ClosureSource::Socket { path: path.clone() };
    }
    if let Some(derivation) = closure_network {
        return ClosureSource::Network {
            derivation: derivation.clone(),
        };
    }
    ClosureSource::Store
}

fn request_closure_source(request: &Request) -> ClosureSource {
    if let Request::Install(arguments) = request {
        return closure_source(
            arguments.closure_socket.as_ref(),
            arguments.closure_network.as_ref(),
        );
    }
    ClosureSource::Store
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
            Request::Activate { entry } => self.try_activate(entry),
            Request::Boot { source, root } => {
                let root_directory = root.as_deref();
                return self.boot_exit_code(source, root_directory);
            }
            Request::Switch {
                source, host, port, ..
            } => return self.remote_or_local_switch_exit_code(source, host.as_deref(), *port),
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
                .map(|()| Vec::new()),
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
            Request::Split {
                directory,
                recipients,
            } => self.try_split(directory, recipients),
            Request::Seal {
                encrypted_file,
                recipients,
            } => self.try_seal(encrypted_file, recipients),
            Request::Extract {
                document,
                name,
                key_file,
            } => return self.extraction_exit_code(document, name, key_file),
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
                report,
                confirmation,
                key_file,
                passphrase_file,
            } => {
                let key_choice = KeyChoice {
                    key_file: key_file.clone(),
                    passphrase_file: passphrase_file.clone(),
                };
                return self.migration_exit_code(generation, *report, *confirmation, key_choice);
            }
        };
        outcome_exit_code(outcome)
    }

    fn try_activate(&self, entry: &str) -> Result<Vec<String>, Error> {
        let generation = try_resolve_generation(entry)?;
        self.transition.try_activate(&generation)?;
        let ordinal = self
            .transition
            .try_read_generation_ordinal(machine_generation(&generation))?;
        Ok(vec![activation_line(&generation, ordinal)])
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
            let ordinal = self
                .transition
                .try_read_generation_ordinal(&store_generation)?;
            Ok(vec![boot_line(ordinal)])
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
            let ordinal = self
                .transition
                .try_read_generation_ordinal(&store_generation)?;
            Ok(vec![switch_line(ordinal)])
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

fn card_recipient_lines(card_recipients: &[CardRecipient]) -> Vec<String> {
    card_recipients
        .iter()
        .map(|card_recipient| {
            format!(
                "card {} seals for {}",
                card_recipient.serial, card_recipient.recipient
            )
        })
        .collect()
}

fn outcome_exit_code(outcome: Result<Vec<String>, Error>) -> ExitCode {
    match outcome {
        Ok(lines) => {
            for line in lines {
                writeln!(std::io::stdout(), "cymenixos: {line}").ok();
            }
            ExitCode::SUCCESS
        }
        Err(error) => error_exit_code(&error),
    }
}

fn report_exit_code(storage_report: &StorageReport) -> ExitCode {
    match storage_report.verdict() {
        ReportVerdict::Agreement => ExitCode::SUCCESS,
        ReportVerdict::Change => ExitCode::from(ABSENCE_STATUS),
        ReportVerdict::Migration => ExitCode::from(MIGRATION_STATUS),
        ReportVerdict::Contradiction => ExitCode::from(CONTRADICTION_STATUS),
        ReportVerdict::Lock => ExitCode::FAILURE,
    }
}

fn split_error(description: &impl ToString) -> Error {
    Error::Secret {
        description: description.to_string(),
    }
}

fn try_collect_secrets(
    value: &serde_json::Value,
    path: &mut Vec<String>,
    secrets: &mut Vec<NamedSecret>,
) -> Result<(), Error> {
    let text = match value {
        serde_json::Value::Object(entries) => {
            for (key, entry) in entries {
                path.push(key.clone());
                try_collect_secrets(entry, path, secrets)?;
                path.pop();
            }
            return Ok(());
        }
        serde_json::Value::Array(_) => {
            let description = format!("the list at {} has no name for each item", path.join("/"));
            return Err(split_error(&description));
        }
        serde_json::Value::String(text) => text.clone(),
        serde_json::Value::Null => String::new(),
        serde_json::Value::Bool(_) | serde_json::Value::Number(_) => value.to_string(),
    };
    secrets.push(NamedSecret {
        name: path.join("/"),
        text,
    });
    Ok(())
}

fn try_compose_decryption_request(
    encrypted_files: &[String],
    maybe_purpose: Option<&str>,
) -> Result<DecryptionRequest, Error> {
    if maybe_purpose.is_none() && encrypted_files.len() != 1 {
        return Err(Error::Card {
            description: "several files need one --purpose".to_owned(),
        });
    }
    Ok(DecryptionRequest {
        purpose: maybe_purpose.map(str::to_owned),
        encrypted_files: encrypted_files.to_vec(),
    })
}

fn try_read_firmware_digest(maybe_image: Option<&str>) -> Result<Option<String>, Error> {
    let Some(image) = maybe_image else {
        return Ok(None);
    };
    let content = fs::read(image).map_err(|error| Error::Unlock {
        description: format!("{image}: {error}"),
    })?;
    Ok(Some(digest::digest_text(&content)))
}

fn error_exit_code(error: &Error) -> ExitCode {
    writeln!(std::io::stderr(), "error: cymenixos: {error}").ok();
    error_code(error)
}

impl Program {
    fn next_exit_code(&self, flavor: &str, ordinal: Option<usize>) -> ExitCode {
        let privilege = match self.machine_update.try_read_privilege() {
            Ok(privilege) => privilege,
            Err(error) => return error_exit_code(&error),
        };
        match privilege {
            Privilege::Root => {
                let outcome = self
                    .transition
                    .try_select_next(flavor, ordinal)
                    .map(|selection| vec![selection_line(flavor, ordinal, &selection)]);
                outcome_exit_code(outcome)
            }
            Privilege::Account => {
                let selection = ElevatedSelection {
                    flavor: flavor.to_owned(),
                    ordinal,
                };
                match self.machine_update.try_elevate_selection(&selection) {
                    Ok(TransitionStatus::Success) => ExitCode::SUCCESS,
                    Ok(TransitionStatus::Refusal { status }) => ExitCode::from(status),
                    Err(error) => error_exit_code(&error),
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
            Err(error) => error_exit_code(&error),
        }
    }

    fn installation_exit_code(&self, arguments: &InstallationArguments) -> ExitCode {
        let InstallationArguments {
            generation,
            report,
            overwrites,
            key_file,
            passphrase_file,
            closure,
            closure_socket,
            closure_network,
            declaration,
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
        let resolution = if declaration.is_some() {
            Ok(generation.clone())
        } else {
            try_resolve_store_path(generation)
        };
        let store_generation = match resolution {
            Ok(store_generation) => store_generation,
            Err(error) => return error_exit_code(&error),
        };
        if *report {
            let request = InspectionRequest {
                generation: declaration.clone().unwrap_or(store_generation),
                key_choice,
                consents,
            };
            return match self.storage.resolve_query(request) {
                Ok(storage_report) => report_exit_code(&storage_report),
                Err(error) => error_exit_code(&error),
            };
        }
        let request = InstallationRequest {
            generation: store_generation.clone(),
            key_choice,
            closure_directory: closure.clone(),
            closure_source: closure_source(closure_socket.as_ref(), closure_network.as_ref()),
            declaration_directory: declaration.clone(),
            consents,
            secrets: secrets.clone(),
            copies: copies.clone(),
        };
        match self.storage.dispatch_command(request) {
            Ok(_) => {
                let ordinal = installation_transition()
                    .try_read_generation_ordinal(&store_generation)
                    .ok()
                    .flatten();
                let line = installation_line(ordinal);
                writeln!(std::io::stdout(), "cymenixos: {line}").ok();
                ExitCode::SUCCESS
            }
            Err(error) => error_exit_code(&error),
        }
    }

    fn migration_exit_code(
        &self,
        generation: &str,
        report: bool,
        confirmation: bool,
        key_choice: KeyChoice,
    ) -> ExitCode {
        let store_generation = match try_resolve_store_path(generation) {
            Ok(store_generation) => store_generation,
            Err(error) => return error_exit_code(&error),
        };
        if report {
            let request = InspectionRequest {
                generation: store_generation,
                key_choice,
                consents: Vec::new(),
            };
            return match self.storage.resolve_query(request) {
                Ok(storage_report) => report_exit_code(&storage_report),
                Err(error) => error_exit_code(&error),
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
            Ok(storage_report) => {
                if storage_report.verdict() == ReportVerdict::Agreement {
                    writeln!(std::io::stdout(), "cymenixos: migrated").ok();
                }
                report_exit_code(&storage_report)
            }
            Err(error) => error_exit_code(&error),
        }
    }

    fn try_transition_home(&self, request: &HomeRequest) -> Result<Vec<String>, Error> {
        let state_directory = try_read_state_directory()?;
        match request {
            HomeRequest::Activate { home_generation } => {
                let store_generation = try_resolve_store_path(home_generation)?;
                self.home_transition
                    .try_activate_home(&store_generation, &state_directory)?;
                Ok(vec![home_activation_line(&account_name())])
            }
            HomeRequest::Switch { store_path } => {
                self.home_transition
                    .try_switch_home(store_path, &state_directory)?;
                let ordinal = self
                    .home_transition
                    .try_read_home_ordinal(&state_directory)?;
                Ok(vec![home_switch_line(&account_name(), ordinal)])
            }
            HomeRequest::RollBack => {
                self.home_transition.try_roll_back_home(&state_directory)?;
                let ordinal = self
                    .home_transition
                    .try_read_home_ordinal(&state_directory)?;
                Ok(vec![home_return_line(&account_name(), ordinal)])
            }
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
                    CardGathering::Collection { card_count: 0 }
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
            CardRequest::Decryption {
                encrypted_files,
                place,
                output,
                purpose,
                ..
            } => match try_compose_decryption_request(encrypted_files, purpose.as_deref()) {
                Ok(request) => self.decryption_exit_code(&request, place.is_some(), output),
                Err(error) => error_exit_code(&error),
            },
            CardRequest::Split {
                document,
                directory,
                kinds,
                recipients,
            } => outcome_exit_code(self.try_divide(document, directory, kinds, recipients)),
            CardRequest::Recipients { place } => self.recipients_exit_code(place.is_some()),
            CardRequest::Sealing {
                relying_party,
                passphrase_source,
                passphrase_name,
                passphrase_decryption,
                salt,
                firmware_image,
            } => {
                let maybe_salt = salt.as_ref();
                let maybe_firmware_image = firmware_image.as_deref();
                let outcome = self.try_read_card_seals(
                    relying_party,
                    passphrase_source,
                    passphrase_name,
                    passphrase_decryption,
                    maybe_salt,
                    maybe_firmware_image,
                );
                outcome_exit_code(outcome)
            }
            CardRequest::Reseal {
                encrypted_files,
                recipients,
            } => {
                let request = ResealingRequest {
                    encrypted_files: encrypted_files.clone(),
                    recipients: recipients.clone(),
                };
                outcome_exit_code(self.card_access.try_reseal(&request))
            }
            CardRequest::Identity => match self.try_derive_identity() {
                Ok(identity) => {
                    if writeln!(std::io::stdout(), "{identity}").is_ok() {
                        ExitCode::SUCCESS
                    } else {
                        ExitCode::FAILURE
                    }
                }
                Err(error) => error_exit_code(&error),
            },
        }
    }

    fn try_derive_identity(&self) -> Result<String, Error> {
        let mut sealing_key = String::new();
        std::io::stdin()
            .read_to_string(&mut sealing_key)
            .map_err(|error| Error::Card {
                description: format!("the sealing key on the standard input: {error}"),
            })?;
        self.card_access.try_derive_identity(sealing_key.trim())
    }

    fn try_read_card_seals(
        &self,
        relying_party: &str,
        passphrase_source: &str,
        passphrase_name: &str,
        passphrase_decryption: &str,
        maybe_salt: Option<&String>,
        maybe_firmware_image: Option<&str>,
    ) -> Result<Vec<String>, Error> {
        let passphrase = PassphraseSecret::from(PassphraseSecretParts {
            source: passphrase_source.to_owned(),
            name: passphrase_name.to_owned(),
            decryption: Tool::from(passphrase_decryption),
        });
        let maybe_firmware_digest = try_read_firmware_digest(maybe_firmware_image)?;
        let challenge = SealingChallenge {
            relying_party: relying_party.to_owned(),
            passphrase,
            maybe_salt: maybe_salt.cloned(),
            maybe_firmware_digest,
        };
        let seals = self.card_access.try_read_card_seals(&challenge)?;
        Ok(seals.iter().map(ToString::to_string).collect())
    }

    fn decryption_exit_code(
        &self,
        request: &DecryptionRequest,
        worker_presence: bool,
        outputs: &[String],
    ) -> ExitCode {
        let encrypted_files = &request.encrypted_files;
        let shape_error = |description: String| Error::Card { description };
        if !worker_presence && outputs.is_empty() && encrypted_files.len() != 1 {
            let description = "several files need an --output each".to_owned();
            return error_exit_code(&shape_error(description));
        }
        if !outputs.is_empty() && outputs.len() != encrypted_files.len() {
            let description = format!(
                "{} outputs for {} files",
                outputs.len(),
                encrypted_files.len()
            );
            return error_exit_code(&shape_error(description));
        }
        let secrets = match self.card_access.try_decrypt_secrets(request) {
            Ok(secrets) => secrets,
            Err(error) => return error_exit_code(&error),
        };
        if worker_presence {
            let text = worker_text(&secrets);
            return match std::io::stdout().write_all(text.as_bytes()) {
                Ok(()) => ExitCode::SUCCESS,
                Err(error) => error_exit_code(&shape_error(format!("standard output: {error}"))),
            };
        }
        if outputs.is_empty() {
            let mut stdout = std::io::stdout();
            for secret in &secrets {
                if let Err(error) = stdout.write_all(secret) {
                    return error_exit_code(&shape_error(format!("standard output: {error}")));
                }
            }
            return ExitCode::SUCCESS;
        }
        for (secret, output) in secrets.iter().zip(outputs) {
            if let Err(error) = std::fs::write(output, secret) {
                return error_exit_code(&shape_error(format!("{output}: {error}")));
            }
        }
        ExitCode::SUCCESS
    }

    fn extraction_exit_code(&self, document: &str, name: &str, key_file: &str) -> ExitCode {
        let request = ExtractionRequest {
            document: document.to_owned(),
            name: name.to_owned(),
            key_file: key_file.to_owned(),
        };
        let secret = match self.secret_retrieval.try_retrieve_secret(&request) {
            Ok(secret) => secret,
            Err(error) => return error_exit_code(&error),
        };
        match std::io::stdout().write_all(&secret) {
            Ok(()) => ExitCode::SUCCESS,
            Err(error) => {
                let description = format!("standard output: {error}");
                error_exit_code(&Error::Secret { description })
            }
        }
    }

    fn try_split(&self, directory: &str, recipients: &[String]) -> Result<Vec<String>, Error> {
        let mut text = String::new();
        std::io::stdin()
            .read_to_string(&mut text)
            .map_err(|error| split_error(&error))?;
        let document: serde_json::Value =
            serde_json::from_str(&text).map_err(|error| split_error(&error))?;
        let mut secrets = Vec::new();
        try_collect_secrets(&document, &mut Vec::new(), &mut secrets)?;
        let request = SplittingRequest {
            secrets,
            directory: directory.to_owned(),
            recipients: recipients.to_vec(),
        };
        self.secret_sealing
            .try_split(&request)
            .map(|files| files.iter().map(|file| format!("sealed {file}")).collect())
    }

    fn recipients_exit_code(&self, worker_presence: bool) -> ExitCode {
        let reading = if worker_presence {
            self.card_access.try_read_card_recipients()
        } else {
            self.secret_division.try_read_card_recipients()
        };
        let card_recipients = match reading {
            Ok(card_recipients) => card_recipients,
            Err(error) => return error_exit_code(&error),
        };
        if worker_presence {
            let text = recipient_lines(&card_recipients);
            return match std::io::stdout().write_all(text.as_bytes()) {
                Ok(()) => ExitCode::SUCCESS,
                Err(error) => {
                    let description = format!("standard output: {error}");
                    error_exit_code(&Error::Card { description })
                }
            };
        }
        outcome_exit_code(Ok(card_recipient_lines(&card_recipients)))
    }

    fn try_divide(
        &self,
        document: &str,
        directory: &str,
        kinds: &[String],
        recipients: &[String],
    ) -> Result<Vec<String>, Error> {
        let mut kind_files = Vec::new();
        for kind in kinds {
            let Some((kind_name, file_name)) = kind.split_once('=') else {
                let description = format!("the kind {kind} names no file after `=`");
                return Err(Error::Secret { description });
            };
            kind_files.push(KindFile {
                kind: kind_name.to_owned(),
                file_name: file_name.to_owned(),
            });
        }
        let recipients = if recipients.is_empty() {
            let card_recipients = self.secret_division.try_read_card_recipients()?;
            for line in card_recipient_lines(&card_recipients) {
                writeln!(std::io::stdout(), "cymenixos: {line}").ok();
            }
            card_recipients
                .into_iter()
                .map(|card_recipient| card_recipient.recipient)
                .collect()
        } else {
            recipients.to_vec()
        };
        let request = DivisionRequest {
            document: document.to_owned(),
            directory: directory.to_owned(),
            kind_files,
            recipients,
        };
        self.secret_division
            .try_divide(&request)
            .map(|files| files.iter().map(|file| format!("sealed {file}")).collect())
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

    fn remote_or_local_switch_exit_code(
        &self,
        source: &GenerationSource,
        maybe_host: Option<&str>,
        port: u16,
    ) -> ExitCode {
        match maybe_host {
            Some(host) => outcome_exit_code(self.try_switch_remote(source, host, port)),
            None => self.switch_exit_code(source),
        }
    }

    fn try_switch_remote(
        &self,
        source: &GenerationSource,
        host: &str,
        port: u16,
    ) -> Result<Vec<String>, Error> {
        let Some(generation) = source.generation.as_deref() else {
            return Err(Error::RemoteHost {
                phase: "switch".to_owned(),
                description: "a switch of another host needs a generation".to_owned(),
            });
        };
        let store_generation = try_resolve_store_path(generation)?;
        let address = RemoteAddress {
            host: host.to_owned(),
            port,
        };
        self.remote_switch
            .try_switch(&address, &store_generation)
            .map(|()| vec![format!("{host} switched")])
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
            passphrase_source,
            passphrase_name,
            passphrase_decryption,
            cards,
            partial_cards,
            firmware_image,
        } = arguments;
        let maybe_firmware_image = firmware_image.as_deref();
        let maybe_firmware_digest = try_read_firmware_digest(maybe_firmware_image)?;
        let passphrase = passphrase_secret(
            passphrase_source.as_deref(),
            passphrase_name.as_deref(),
            passphrase_decryption.as_deref(),
        );
        let challenge = CardChallenge {
            relying_party: relying_party.clone(),
            salt: salt.clone(),
        };
        let EnrollmentOutcome { keys, notes } = self.remote_unlock.try_enroll(
            &challenge,
            passphrase.as_ref(),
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
                phase: "arguments".to_owned(),
                description: "a deployment names a generation with --image and --closure, \
                              or a machine with --flake"
                    .to_owned(),
            });
        };
        let machine_text = match &machine {
            DeploymentMachine::Realisation { .. } => "the generation".to_owned(),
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
        self.remote_deployment.try_deploy(&request).map(|notes| {
            let mut lines = notes;
            lines.push(format!("deployed {machine_text} onto {host}"));
            lines
        })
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

    #[test]
    fn a_card_decryption_of_several_files_states_its_purpose_once() {
        let encrypted_files = vec!["first.age".to_owned(), "second.age".to_owned()];

        let request = try_compose_decryption_request(&encrypted_files, Some("the secrets of oro"));

        assert_eq!(
            request,
            Ok(DecryptionRequest {
                purpose: Some("the secrets of oro".to_owned()),
                encrypted_files,
            })
        );
    }

    #[test]
    fn a_card_decryption_of_several_files_without_a_purpose_is_an_error() {
        let encrypted_files = vec!["first.age".to_owned(), "second.age".to_owned()];

        let request = try_compose_decryption_request(&encrypted_files, None);

        assert_eq!(
            request,
            Err(Error::Card {
                description: "several files need one --purpose".to_owned(),
            })
        );
    }

    #[test]
    fn a_switch_of_another_host_logs_in_as_the_account_it_names() {
        let request = Request::Switch {
            source: GenerationSource {
                generation: Some("/nix/store/a-generation".to_owned()),
                flake: None,
                build_arguments: Vec::new(),
            },
            host: Some("oro".to_owned()),
            port: 22,
            account: Some("clemens".to_owned()),
        };

        let account = deployment_account(&request);

        assert_eq!(account, "clemens");
    }

    #[test]
    fn the_card_decryption_of_an_adapter_of_the_secrets_races_every_card_here_and_forwarded() {
        let request = Request::Card {
            request: CardRequest::Decryption {
                encrypted_files: vec!["/nix/store/a-passphrase.age".to_owned()],
                place: None,
                identity: None,
                output: Vec::new(),
                purpose: None,
            },
        };

        let reach = decryption_reach(&request);

        assert_eq!(
            reach,
            DecryptionReach::Race {
                program: PROGRAM_PATH.to_owned()
            }
        );
    }

    #[test]
    fn an_enrollment_reads_its_passphrase_from_the_decryption_it_names() {
        let passphrase = passphrase_secret(
            Some("/nix/store/a-passphrase.age"),
            Some("unlocking/passphrase"),
            Some("/nix/store/a-secrets/bin/card_decryption"),
        );

        assert_eq!(
            passphrase.map(|secret| secret.decryption().text().to_owned()),
            Some("/nix/store/a-secrets/bin/card_decryption".to_owned())
        );
        assert_eq!(passphrase_secret(None, None, None), None);
    }
}
