use core::fmt;

use crate::machine_update::update_phase::UpdatePhase;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Record {
        path: String,
        description: String,
    },
    FileSystem {
        path: String,
        description: String,
    },
    State {
        description: String,
    },
    AccountDatabase {
        description: String,
    },
    Profile {
        description: String,
    },
    Program {
        path: String,
        description: String,
    },
    CostExcess {
        cost: String,
    },
    AccountAllocation {
        description: String,
    },
    IdentifierAbsence {
        account_name: String,
    },
    PreviousGenerationAbsence,
    GenerationAbsence {
        ordinal: usize,
        generation_count: usize,
    },
    FlavorAbsence {
        flavor: String,
        ordinal: usize,
    },
    EnvironmentAbsence,
    EnvironmentSize {
        path: String,
        size: usize,
        length: usize,
    },
    PackageStore {
        store_path: String,
        description: String,
    },
    PackageClosure {
        description: String,
    },
    PackageLocation {
        description: String,
    },
    StoreProtection {
        description: String,
    },
    CurrentGenerationAbsence,
    DefaultFlavorAbsence {
        default_flavor: String,
        flavors: Vec<String>,
    },
    FlavorGenerationForm {
        path: String,
    },
    StoragePort {
        port: String,
        description: String,
    },
    StorageDeclaration {
        description: String,
    },
    StorageContradiction {
        serials: Vec<String>,
    },
    StorageLock,
    StorageMigrationPending,
    StorageConfirmationAbsence,
    StorageKeyAbsence {
        key_source: String,
    },
    StorageKeyPersistence,
    StorageShrinkageAbsence {
        device: String,
    },
    StorageVolumeAbsence {
        device: String,
    },
    StorageOccupation {
        device: String,
    },
    StorageDifference,
    BootSpaceShortage {
        needed_bytes: u64,
        available_bytes: u64,
    },
    VolumeGrowth {
        program: String,
        description: String,
    },
    RemoteHost {
        phase: String,
        description: String,
    },
    Wake {
        description: String,
    },
    Unlock {
        description: String,
    },
    Card {
        description: String,
    },
    Secret {
        description: String,
    },
    MachineUpdate {
        phase: UpdatePhase,
        description: String,
    },
    Explanation {
        description: String,
    },
}

pub(crate) fn record_error(path: &str, description: &impl fmt::Display) -> Error {
    Error::Record {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

pub(crate) fn file_system_error(path: &str, description: &impl fmt::Display) -> Error {
    Error::FileSystem {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

pub(crate) fn state_error(description: &impl fmt::Display) -> Error {
    Error::State {
        description: description.to_string(),
    }
}

pub(crate) fn profile_error(description: &impl fmt::Display) -> Error {
    Error::Profile {
        description: description.to_string(),
    }
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Record {
                path: _,
                description,
            } => write!(formatter, "record: {description}"),
            Self::FileSystem { path, description } => write!(formatter, "{path}: {description}"),
            Self::State { description } => write!(formatter, "state: {description}"),
            Self::AccountDatabase { description } => {
                write!(formatter, "account database: {description}")
            }
            Self::Profile { description } => write!(formatter, "profile: {description}"),
            Self::Program {
                path: _,
                description,
            } => write!(formatter, "program: {description}"),
            Self::CostExcess { cost } => write!(formatter, "change needs {cost}, use boot"),
            Self::StoragePort { .. }
            | Self::StorageDeclaration { .. }
            | Self::StorageContradiction { .. }
            | Self::StorageLock
            | Self::StorageMigrationPending
            | Self::StorageConfirmationAbsence
            | Self::StorageKeyAbsence { .. }
            | Self::StorageKeyPersistence
            | Self::StorageShrinkageAbsence { .. }
            | Self::StorageVolumeAbsence { .. }
            | Self::StorageDifference
            | Self::StorageOccupation { .. } => self.write_storage(formatter),
            Self::BootSpaceShortage {
                needed_bytes,
                available_bytes,
            } => write!(
                formatter,
                "boot files need {needed_bytes} bytes, {available_bytes} available after growth \
                 and retention, nothing written"
            ),
            Self::VolumeGrowth {
                program,
                description,
            } => write!(formatter, "growth {program}: {description}"),
            Self::RemoteHost { phase, description } => {
                write!(formatter, "deployment {phase}: {description}")
            }
            Self::Wake { description } => write!(formatter, "wake {description}"),
            Self::Unlock { description } => write!(formatter, "unlock {description}"),
            Self::Card { description } => write!(formatter, "card: {description}"),
            Self::Secret { description } => write!(formatter, "secret: {description}"),
            Self::MachineUpdate { phase, description } => {
                write!(formatter, "{phase}: {description}")
            }
            Self::Explanation { description } => write!(formatter, "explain: {description}"),
            Self::AccountAllocation { description } => {
                write!(formatter, "allocation: {description}")
            }
            Self::IdentifierAbsence { account_name } => {
                write!(formatter, "account {account_name}: no identifier")
            }
            Self::PreviousGenerationAbsence => formatter.write_str("no previous generation"),
            Self::GenerationAbsence {
                ordinal,
                generation_count,
            } => write!(
                formatter,
                "no generation {ordinal}, the machine has {generation_count}"
            ),
            Self::FlavorAbsence { flavor, ordinal } => {
                write!(formatter, "generation {ordinal} has no flavor {flavor}")
            }
            Self::EnvironmentAbsence => {
                formatter.write_str("the bootloader retains no environment for the next start")
            }
            Self::EnvironmentSize { path, size, length } => write!(
                formatter,
                "{path}: environment of {length} bytes fills no block of {size} bytes"
            ),
            Self::PackageStore {
                store_path: _,
                description,
            } => write!(formatter, "build failed: {description}"),
            Self::PackageClosure { description } | Self::PackageLocation { description } => {
                formatter.write_str(description)
            }
            Self::StoreProtection { description } => write!(formatter, "store: {description}"),
            Self::CurrentGenerationAbsence => formatter.write_str("no current generation"),
            Self::DefaultFlavorAbsence {
                default_flavor,
                flavors,
            } => {
                let flavor_list = flavors.join(", ");
                write!(
                    formatter,
                    "default flavor {default_flavor} not among {flavor_list}"
                )
            }
            Self::FlavorGenerationForm { path } => write!(
                formatter,
                "{path}: not <machine generation>/flavors/<flavor>"
            ),
        }
    }
}

impl Error {
    fn write_storage(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::StoragePort { port, description } => write!(formatter, "{port}: {description}"),
            Self::StorageDeclaration { description } => {
                write!(formatter, "storage declaration: {description}")
            }
            Self::StorageContradiction { serials } => write!(
                formatter,
                "storage contradicts the disks {}, no consent to overwrite them",
                serials.join(", ")
            ),
            Self::StorageLock => write!(
                formatter,
                "storage has locked layers, use --key-file or --passphrase-file"
            ),
            Self::StorageMigrationPending => {
                write!(formatter, "storage waits for a migration, use migrate")
            }
            Self::StorageConfirmationAbsence => {
                write!(formatter, "migration without confirmation")
            }
            Self::StorageKeyAbsence { key_source } => {
                write!(formatter, "no key for {key_source}, use --key-file")
            }
            Self::StorageKeyPersistence => write!(
                formatter,
                "no factor retains the key of a new encryption, use --passphrase-file"
            ),
            Self::StorageShrinkageAbsence { device } => {
                write!(
                    formatter,
                    "{device}: no file system that shrinks for its header"
                )
            }
            Self::StorageVolumeAbsence { device } => write!(formatter, "no volume device {device}"),
            Self::StorageDifference => write!(
                formatter,
                "storage differs from the generation, use install or migrate first"
            ),
            Self::StorageOccupation { device } => {
                write!(formatter, "{device} is not empty, refused")
            }
            Self::Record { .. }
            | Self::FileSystem { .. }
            | Self::State { .. }
            | Self::AccountDatabase { .. }
            | Self::Profile { .. }
            | Self::Program { .. }
            | Self::CostExcess { .. }
            | Self::AccountAllocation { .. }
            | Self::IdentifierAbsence { .. }
            | Self::PreviousGenerationAbsence
            | Self::GenerationAbsence { .. }
            | Self::FlavorAbsence { .. }
            | Self::EnvironmentAbsence
            | Self::EnvironmentSize { .. }
            | Self::PackageStore { .. }
            | Self::PackageClosure { .. }
            | Self::PackageLocation { .. }
            | Self::StoreProtection { .. }
            | Self::CurrentGenerationAbsence
            | Self::DefaultFlavorAbsence { .. }
            | Self::FlavorGenerationForm { .. }
            | Self::BootSpaceShortage { .. }
            | Self::VolumeGrowth { .. }
            | Self::RemoteHost { .. }
            | Self::Wake { .. }
            | Self::Unlock { .. }
            | Self::Card { .. }
            | Self::Secret { .. }
            | Self::MachineUpdate { .. }
            | Self::Explanation { .. } => Ok(()),
        }
    }
}

impl core::error::Error for Error {}

pub(crate) fn storage_error(port: &str, description: &impl fmt::Display) -> Error {
    Error::StoragePort {
        port: port.to_owned(),
        description: description.to_string(),
    }
}
