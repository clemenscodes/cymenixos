pub mod parts;

use core::cell::Cell;
use core::convert::Infallible;
use std::collections::BTreeMap;
use std::collections::BTreeSet;

use transition_core_account::allocation;
use transition_core_account::allocation::parts::AllocationParts;
use transition_core_menu::boot_entry::BootEntry;
use transition_core_menu::boot_entry::parts::BootEntryParts;
use transition_core_menu::firmware::Firmware as MenuFirmware;
use transition_core_menu::menu::Menu;
use transition_core_menu::menu::entry_path;
use transition_core_menu::menu::parts::MenuParts;

use crate::Error;
use crate::account::Account;
use crate::account::allocation::Allocation;
use crate::account::identifier_source::IdentifierSource;
use crate::account::password_source::PasswordSource;
use crate::account_kind::AccountKind;
use crate::activation_occasion::ActivationOccasion;
use crate::boot::record::BootRecord;
use crate::boot::record::files::Files;
use crate::boot::space::BootSpaceDecision;
use crate::boot::space::BootSpaceParts;
use crate::boot::space::BootSpaceRule;
use crate::boot::space::boot_file_name;
use crate::composition::Composition;
use crate::current::generation::CurrentGeneration;
use crate::database::account::DatabaseAccount;
use crate::database::account::parts::DatabaseAccountParts;
use crate::database::group::DatabaseGroup;
use crate::database::group::parts::DatabaseGroupParts;
use crate::entry::Entry;
use crate::entry::content::Content;
use crate::entry::operation::Operation;
use crate::entry::parts::EntryParts;
use crate::entry::presence::Presence;
use crate::error::file_system_error;
use crate::error::profile_error;
use crate::error::record_error;
use crate::error::state_error;
use crate::flavor::generation::FlavorGeneration;
use crate::flavor::generation::parts::FlavorGenerationParts;
use crate::flavor::record::FlavorRecord;
use crate::generation::cost::Cost;
use crate::home::owner::HomeOwner;
use crate::machine_root::MachineRoot;
use crate::package::location::PackageLocation;
use crate::package::locations::PackageLocations;
use crate::package_materialization::relocate_entry;
use crate::package_materialization::summary::PackageSummary;
use crate::port::account_database::AccountDatabase;
use crate::port::activity_log::ActivityLog;
use crate::port::file_system::FileSystem;
use crate::port::file_system::entry_owner::EntryOwner;
use crate::port::file_system::entry_owner::EntryOwnerParts;
use crate::port::package_store::PackageStore;
use crate::port::profile_store::ProfileStore;
use crate::port::program_runner::ProgramRunner;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use crate::port::volume_growth::Growth;
use crate::port::volume_growth::VolumeGrowth;
use crate::synchronizer::Synchronizer;
use crate::synchronizer::parts::SynchronizerParts;
use crate::synchronizer::record_path;
use parts::TransitionParts;

const TREE_NAME: &str = "tree";
const PACKAGE_LOCATIONS_PATH: &str = "/var/lib/cymenixos/packages.json";
const PLAIN_MODES: [u32; 2] = [0o644, 0o755];
const DIRECTORY_MODE: u32 = 0o755;
const TREE_PARAMETER: &str = "cymenixos.tree";
const COMMAND_PATH: &str = "/cymenixos/bin/cymenixos";
const HIERARCHY_REQUEST: &str = "hierarchy";
const RETAINED_GENERATION_COUNT: usize = 2;
const START_NAME: &str = "start";
const HOME_ROOT: &str = "/home/";
const BOOT_SNAPSHOT_DIRECTORY: &str = "/run/cymenixos/boot_snapshot";

pub struct Transition<C: Composition> {
    file_system: C::FileSystem,
    record_reader: C::RecordReader,
    state_store: C::StateStore,
    account_database: C::AccountDatabase,
    profile_store: C::ProfileStore,
    program_runner: C::ProgramRunner,
    volume_growth: C::VolumeGrowth,
    package_store: C::PackageStore,
    hash_function: C::HashFunction,
    activity_log: C::ActivityLog,
    root: MachineRoot,
    package_summary: Cell<Option<PackageSummary>>,
}

struct BootPreparation {
    flavor_generation: FlavorGeneration,
    record: BootRecord,
    kernel_name: String,
    initramfs_name: String,
}

impl<C: Composition> From<TransitionParts<C>> for Transition<C> {
    fn from(parts: TransitionParts<C>) -> Self {
        let TransitionParts {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            program_runner,
            volume_growth,
            package_store,
            hash_function,
            activity_log,
            root,
        } = parts;
        Self {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            program_runner,
            volume_growth,
            package_store,
            hash_function,
            activity_log,
            root,
            package_summary: Cell::new(None),
        }
    }
}

fn base_name(path: &str) -> &str {
    path.rsplit('/').next().unwrap_or(path)
}

fn stale_boot_file_names(
    preparations: &[BootPreparation],
    present_names: &[String],
) -> Vec<String> {
    let stated_names: BTreeSet<&str> = preparations
        .iter()
        .flat_map(|preparation| {
            [
                preparation.kernel_name.as_str(),
                preparation.initramfs_name.as_str(),
            ]
        })
        .collect();
    present_names
        .iter()
        .filter(|name| !companion_presence(&stated_names, name))
        .cloned()
        .collect()
}

fn companion_presence(stated_names: &BTreeSet<&str>, name: &str) -> bool {
    stated_names.iter().any(|stated_name| {
        let companion_prefix = format!("{stated_name}.");
        name == *stated_name || name.starts_with(&companion_prefix)
    })
}

fn directory_containment(outer_directory: &str, inner_directory: &str) -> bool {
    let outer_prefix = format!("{}/", outer_directory.trim_end_matches('/'));
    inner_directory == outer_directory || inner_directory.starts_with(&outer_prefix)
}

fn boot_directories(boot_directory: &str, menu_path: &str) -> Vec<String> {
    let menu_directory = menu_path
        .rsplit_once('/')
        .map_or(menu_path, |(parent, _)| parent);
    if directory_containment(boot_directory, menu_directory) {
        return vec![boot_directory.to_owned()];
    }
    if directory_containment(menu_directory, boot_directory) {
        return vec![menu_directory.to_owned()];
    }
    vec![boot_directory.to_owned(), menu_directory.to_owned()]
}

fn excluded_boot_paths(directory: &str, files_directory: &str) -> Vec<String> {
    let directory_prefix = format!("{}/", directory.trim_end_matches('/'));
    files_directory
        .strip_prefix(&directory_prefix)
        .map(str::to_owned)
        .into_iter()
        .collect()
}

fn boot_snapshot_path(position: usize) -> String {
    format!("{BOOT_SNAPSHOT_DIRECTORY}/{position}")
}

fn menu_relative_path(system_path: &str, mount_point: &str) -> String {
    let trimmed_mount_point = mount_point.trim_end_matches('/');
    let relative_path = system_path
        .strip_prefix(trimmed_mount_point)
        .unwrap_or(system_path);
    if relative_path.starts_with('/') {
        relative_path.to_owned()
    } else {
        format!("/{relative_path}")
    }
}

impl<C: Composition> Transition<C> {
    pub fn try_read_store_path(&self, path: &str) -> Result<String, Error> {
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        Ok(locations
            .maybe_store_path(path)
            .unwrap_or_else(|| path.to_owned()))
    }

    pub fn try_read_hierarchy_location(&self, generation: &str) -> Result<String, Error> {
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        locations
            .maybe_hierarchy_path(generation)
            .ok_or_else(|| Error::PackageLocation {
                description: format!("package: {generation} has no location in the hierarchy"),
            })
    }

    pub fn try_hand_package_locations(&self, root: &str) -> Result<(), Error> {
        let presence = self
            .file_system
            .try_read_presence(PACKAGE_LOCATIONS_PATH)
            .map_err(|error| file_system_error(PACKAGE_LOCATIONS_PATH, &error))?;
        if presence != Presence::Entry {
            return Ok(());
        }
        let text = self
            .file_system
            .try_read_text(PACKAGE_LOCATIONS_PATH)
            .map_err(|error| file_system_error(PACKAGE_LOCATIONS_PATH, &error))?;
        let path = format!("{root}{PACKAGE_LOCATIONS_PATH}");
        self.file_system
            .try_write_text(&path, &text)
            .map_err(|error| file_system_error(&path, &error))?;
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let location_paths: Vec<String> = locations
            .locations()
            .values()
            .map(PackageLocation::path)
            .collect();
        let location_total = location_paths.len();
        for (index, location_path) in location_paths.iter().enumerate() {
            let presence = self
                .file_system
                .try_read_presence(location_path)
                .map_err(|error| file_system_error(location_path, &error))?;
            if presence != Presence::Entry {
                continue;
            }
            let copy = Entry::from(EntryParts {
                path: format!("{root}{location_path}"),
                content: Content::File {
                    source: location_path.clone(),
                    mode: crate::entry::mode::Mode::from(DIRECTORY_MODE),
                    capabilities: None,
                },
            });
            self.file_system
                .try_write_entry(&copy)
                .map_err(|error| file_system_error(copy.path(), &error))?;
            self.activity_log.record(&format!(
                "cymenixos: package {} of {location_total} copied: {}",
                index + 1,
                location_path.rsplit('/').next().unwrap_or(location_path)
            ));
        }
        Ok(())
    }

    pub fn try_write_rooted_hierarchy(&self, generation: &str) -> Result<(), Error> {
        let command_path = format!("{generation}{COMMAND_PATH}");
        let arguments = [HIERARCHY_REQUEST.to_owned(), generation.to_owned()];
        self.program_runner
            .try_complete_program(&command_path, &arguments)
            .map_err(|error| Error::Program {
                path: command_path.clone(),
                description: error.to_string(),
            })
    }

    fn try_read_root_locations(&self) -> Result<PackageLocations, Error> {
        match &self.root {
            MachineRoot::Running => self.state_store.try_read_package_locations(),
            MachineRoot::Directory { path } => {
                self.state_store.try_read_package_locations_below(path)
            }
        }
        .map_err(|error| state_error(&error))
    }

    fn try_read_record_root(&self, generation: &str) -> Result<String, Error> {
        let MachineRoot::Running = self.root else {
            return Ok(generation.to_owned());
        };
        let locations = self.try_read_root_locations()?;
        Ok(locations
            .maybe_hierarchy_path(generation)
            .unwrap_or_else(|| generation.to_owned()))
    }

    fn try_read_tree_source(&self, generation: &str) -> Result<Option<String>, Error> {
        let record_root = self.try_read_record_root(generation)?;
        let path = format!("{record_root}/{TREE_NAME}");
        let maybe_tree = self
            .file_system
            .try_read_canonical_path(&path)
            .map_err(|error| file_system_error(&path, &error))?;
        maybe_tree
            .map(|tree| self.try_read_store_path(&tree))
            .transpose()
    }

    fn try_read_tree_sources(&self, machine_generation: &str) -> Result<BTreeSet<String>, Error> {
        let path = record_path(&self.try_read_record_root(machine_generation)?, "flavors");
        let Ok(flavor_record) = self.record_reader.try_read_flavor_record(&path) else {
            return Ok(BTreeSet::new());
        };
        let mut tree_sources = BTreeSet::new();
        for flavor in flavor_record.menu_flavors() {
            let flavor_generation = FlavorGeneration::from(FlavorGenerationParts {
                machine_generation: machine_generation.to_owned(),
                flavor: flavor.to_owned(),
            });
            tree_sources.extend(self.try_read_tree_source(&flavor_generation.to_string())?);
        }
        Ok(tree_sources)
    }

    fn try_read_flavor_tree(&self, generation: &str) -> Result<Option<String>, Error> {
        let Some(tree_source) = self.try_read_tree_source(generation)? else {
            return Ok(None);
        };
        let locations = self.try_read_root_locations()?;
        let Some(tree) = locations.maybe_hierarchy_path(&tree_source) else {
            return Ok(None);
        };
        let copied_tree = self.root.location_path(&tree);
        let presence = self
            .file_system
            .try_read_presence(&copied_tree)
            .map_err(|error| file_system_error(&copied_tree, &error))?;
        Ok((presence == Presence::Entry).then_some(tree))
    }

    fn try_set_tree_rights(&self, generation: &str, tree: &str) -> Result<(), Error> {
        let synchronizer = self.synchronizer();
        let stated_entries =
            synchronizer.try_read_stated_entries(&self.try_read_record_root(generation)?)?;
        let expanded_entries = synchronizer.try_expand_entries(&stated_entries)?;
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let previous_allocation = self
            .state_store
            .try_read_allocation()
            .map_err(|error| state_error(&error))?;
        let (accounts, _, allocation) = self.try_allocate(generation, previous_allocation)?;
        self.state_store
            .try_write_allocation(&allocation)
            .map_err(|error| state_error(&error))?;
        let homed_accounts: Vec<&Account> = accounts
            .iter()
            .filter(|account| account.home().starts_with(HOME_ROOT))
            .collect();
        let mut home_operations: BTreeMap<String, Vec<Operation>> = BTreeMap::new();
        for entry in &expanded_entries {
            let relocated_entry = relocate_entry(entry, &locations);
            let tree_entry = Entry::from(EntryParts {
                path: format!("{tree}{}", relocated_entry.path()),
                content: relocated_entry.content().clone(),
            });
            let maybe_home = homed_accounts.iter().find(|account| {
                entry
                    .path()
                    .strip_prefix(account.home())
                    .is_some_and(|remainder| remainder.starts_with('/'))
            });
            if let Some(account) = maybe_home {
                let account_operations = home_operations
                    .entry(account.name().to_owned())
                    .or_default();
                if let Content::File { .. } | Content::Link { .. } = entry.content() {
                    account_operations.push(Operation::Removal {
                        path: tree_entry.path().to_owned(),
                    });
                }
                account_operations.push(Operation::Creation { entry: tree_entry });
                continue;
            }
            let is_rights_entry = match entry.content() {
                Content::File {
                    mode, capabilities, ..
                } => capabilities.is_some() || !PLAIN_MODES.contains(&mode.value()),
                Content::Directory { mode } => mode.value() != DIRECTORY_MODE,
                Content::Link { .. } | Content::Mirror { .. } => false,
            };
            if !is_rights_entry {
                continue;
            }
            if let Content::File { .. } = entry.content() {
                self.file_system
                    .try_remove_entry(tree_entry.path())
                    .map_err(|error| file_system_error(tree_entry.path(), &error))?;
            }
            self.file_system
                .try_write_entry(&tree_entry)
                .map_err(|error| file_system_error(tree_entry.path(), &error))?;
        }
        for account in homed_accounts {
            let Some(operations) = home_operations.get(account.name()) else {
                continue;
            };
            let identifier = allocation.maybe_identifier(account.name()).ok_or_else(|| {
                Error::IdentifierAbsence {
                    account_name: account.name().to_owned(),
                }
            })?;
            let owner = EntryOwner::from(EntryOwnerParts {
                home: format!("{tree}{}", account.home()),
                user_identifier: identifier,
                group_identifier: identifier,
            });
            self.file_system
                .try_conduct_owned_operations(&owner, operations)
                .map_err(|error| file_system_error(owner.home(), &error))?;
        }
        Ok(())
    }

    fn try_write_hidden_entries(
        &self,
        stated_entries: &[Entry],
        homed_accounts: &[&Account],
    ) -> Result<(), Error> {
        let expanded_entries = self.synchronizer().try_expand_entries(stated_entries)?;
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let allocation = self
            .state_store
            .try_read_allocation()
            .map_err(|error| state_error(&error))?;
        let mut home_operations: BTreeMap<String, Vec<Operation>> = BTreeMap::new();
        for entry in &expanded_entries {
            let presence = self
                .file_system
                .try_read_presence(entry.path())
                .map_err(|error| file_system_error(entry.path(), &error))?;
            if presence != Presence::Absence {
                continue;
            }
            let hidden_entry = relocate_entry(entry, &locations);
            let maybe_home = homed_accounts.iter().find(|account| {
                entry
                    .path()
                    .strip_prefix(account.home())
                    .is_some_and(|remainder| remainder.starts_with('/'))
            });
            if let Some(account) = maybe_home {
                home_operations
                    .entry(account.name().to_owned())
                    .or_default()
                    .push(Operation::Creation {
                        entry: hidden_entry,
                    });
                continue;
            }
            self.file_system
                .try_write_entry(&hidden_entry)
                .map_err(|error| file_system_error(hidden_entry.path(), &error))?;
        }
        for account in homed_accounts {
            let Some(operations) = home_operations.get(account.name()) else {
                continue;
            };
            let identifier = allocation.maybe_identifier(account.name()).ok_or_else(|| {
                Error::IdentifierAbsence {
                    account_name: account.name().to_owned(),
                }
            })?;
            let owner = EntryOwner::from(EntryOwnerParts {
                home: account.home().to_owned(),
                user_identifier: identifier,
                group_identifier: identifier,
            });
            self.file_system
                .try_conduct_owned_operations(&owner, operations)
                .map_err(|error| file_system_error(account.home(), &error))?;
        }
        Ok(())
    }

    fn try_set_hierarchy_rights(&self, machine_generation: &str) -> Result<(), Error> {
        let path = record_path(machine_generation, "flavors");
        let Ok(flavor_record) = self.record_reader.try_read_flavor_record(&path) else {
            return Ok(());
        };
        for flavor in flavor_record.menu_flavors() {
            let flavor_generation = FlavorGeneration::from(FlavorGenerationParts {
                machine_generation: machine_generation.to_owned(),
                flavor: flavor.to_owned(),
            });
            let generation = flavor_generation.to_string();
            if let Some(tree) = self.try_read_flavor_tree(&generation)? {
                self.try_set_tree_rights(&generation, &tree)?;
            }
        }
        Ok(())
    }

    pub fn try_write_hierarchy(&self, machine_generation: &str) -> Result<(), Error> {
        let tree_sources = self.try_read_tree_sources(machine_generation)?;
        let package_summary = self
            .synchronizer()
            .try_write_generation_packages(machine_generation, &tree_sources)?;
        self.package_summary.replace(Some(package_summary));
        Ok(())
    }

    pub fn try_install_hierarchy(&self, machine_generation: &str) -> Result<(), Error> {
        self.try_write_hierarchy(machine_generation)?;
        self.try_set_hierarchy_rights(machine_generation)
    }

    pub fn try_activate_location(&self, location: &str) -> Result<String, Error> {
        let generation = self.try_read_store_path(location)?;
        self.try_activate(&generation)?;
        Ok(generation)
    }

    pub fn try_activate(&self, generation: &str) -> Result<(), Error> {
        if let MachineRoot::Running = self.root {
            self.package_store
                .try_protect_store()
                .map_err(|error| Error::StoreProtection {
                    description: error.to_string(),
                })?;
        }
        self.try_activate_on(generation, ActivationOccasion::Start)
    }

    fn try_activate_on(&self, generation: &str, occasion: ActivationOccasion) -> Result<(), Error> {
        let synchronizer = self.synchronizer();
        let stated_entries =
            synchronizer.try_read_stated_entries(&self.try_read_record_root(generation)?)?;
        let accounts_path = record_path(&self.try_read_record_root(generation)?, "accounts");
        let accounts = self
            .record_reader
            .try_read_accounts(&accounts_path)
            .map_err(|error| record_error(&accounts_path, &error))?;
        let homed_accounts: Vec<&Account> = accounts
            .iter()
            .filter(|account| account.home().starts_with(HOME_ROOT))
            .collect();
        let homes: Vec<String> = homed_accounts
            .iter()
            .map(|account| account.home().to_owned())
            .collect();
        let tree_sources = match FlavorGeneration::try_from(generation) {
            Ok(flavor_generation) => {
                self.try_read_tree_sources(flavor_generation.machine_generation())?
            }
            Err(_) => self.try_read_tree_source(generation)?.into_iter().collect(),
        };
        let mounted_tree = self
            .state_store
            .try_read_mounted_tree()
            .map_err(|error| state_error(&error))?;
        let is_tree_mounted = occasion == ActivationOccasion::Start
            && mounted_tree.is_some()
            && mounted_tree == self.try_read_flavor_tree(generation)?;
        if is_tree_mounted {
            self.try_realize_accounts(generation)?;
            self.try_write_hidden_entries(&stated_entries, &homed_accounts)?;
            return synchronizer.try_mark_current_generation(generation);
        }
        let outcome = synchronizer.try_synchronize_entries(
            &stated_entries,
            generation,
            occasion,
            &homes,
            &tree_sources,
        )?;
        self.package_summary.replace(Some(outcome.package_summary));
        self.try_realize_accounts(generation)?;
        let allocation = self
            .state_store
            .try_read_allocation()
            .map_err(|error| state_error(&error))?;
        for account in homed_accounts {
            let Some(operations) = outcome.home_operations.get(account.home()) else {
                continue;
            };
            let identifier = allocation.maybe_identifier(account.name()).ok_or_else(|| {
                Error::IdentifierAbsence {
                    account_name: account.name().to_owned(),
                }
            })?;
            let owner = EntryOwner::from(EntryOwnerParts {
                home: account.home().to_owned(),
                user_identifier: identifier,
                group_identifier: identifier,
            });
            self.file_system
                .try_conduct_owned_operations(&owner, operations)
                .map_err(|error| file_system_error(account.home(), &error))?;
        }
        synchronizer.try_mark_current_generation(generation)
    }

    pub fn try_start(&self) -> Result<Infallible, Error> {
        let current = self.synchronizer().try_read_current_generation()?;
        let CurrentGeneration::Presence { path } = current else {
            return Err(Error::CurrentGenerationAbsence);
        };
        let store_path = record_path(&path, START_NAME);
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let arguments = Vec::new();
        let hierarchy_description = match locations.maybe_hierarchy_path(&store_path) {
            Some(hierarchy_path) => {
                let error = self
                    .program_runner
                    .try_replace_program(&hierarchy_path, &arguments);
                format!("{hierarchy_path}: {error}, ")
            }
            None => String::new(),
        };
        let error = self
            .program_runner
            .try_replace_program(&store_path, &arguments);
        Err(Error::Program {
            path: store_path,
            description: format!("{hierarchy_description}{error}"),
        })
    }

    #[must_use]
    pub fn maybe_package_summary(&self) -> Option<PackageSummary> {
        self.package_summary.get()
    }

    pub fn try_read_generation_ordinal(
        &self,
        machine_generation: &str,
    ) -> Result<Option<u64>, Error> {
        self.profile_store
            .try_read_generation_ordinal(machine_generation)
            .map_err(|error| profile_error(&error))
    }

    pub fn try_boot(&self, machine_generation: &str) -> Result<(), Error> {
        let mut machine_generations = self
            .profile_store
            .try_list_generations()
            .map_err(|error| profile_error(&error))?;
        machine_generations.retain(|generation| generation != machine_generation);
        machine_generations.push(machine_generation.to_owned());
        let newest_flavor_record = self.try_read_flavor_record(machine_generation)?;
        let newest_flavor_generation_parts = FlavorGenerationParts {
            machine_generation: machine_generation.to_owned(),
            flavor: newest_flavor_record.default_flavor().to_owned(),
        };
        let newest_flavor_generation = FlavorGeneration::from(newest_flavor_generation_parts);
        let newest_generation = newest_flavor_generation.to_string();
        let newest_record_path = record_path(&newest_generation, "boot");
        let newest_record = self
            .record_reader
            .try_read_boot_record(&newest_record_path)
            .map_err(|error| record_error(&newest_record_path, &error))?;
        let files = newest_record.files();
        let files_directory = format!("{}/files", files.directory());
        let copied_files_directory = self.root.location_path(&files_directory);
        let (preparations, released_generations) =
            self.try_settle_boot_space(files, &copied_files_directory, &mut machine_generations)?;
        let record_menu = newest_record.menu();
        let directories = boot_directories(files.directory(), record_menu.path());
        self.try_save_boot_directories(&directories, &files_directory)?;
        let writing = self.try_write_boot(
            &newest_generation,
            &newest_record,
            &preparations,
            &machine_generations,
            &files_directory,
        );
        if let Err(error) = writing {
            return Err(self.restoration_error(&directories, &files_directory, error));
        }
        self.profile_store
            .try_add_generation(machine_generation)
            .map_err(|error| profile_error(&error))?;
        self.file_system
            .try_remove_entry(BOOT_SNAPSHOT_DIRECTORY)
            .map_err(|error| file_system_error(BOOT_SNAPSHOT_DIRECTORY, &error))?;
        let present_names = self.try_read_boot_file_names(&copied_files_directory)?;
        let stale_names = stale_boot_file_names(&preparations, &present_names);
        self.try_remove_boot_files(&copied_files_directory, &stale_names)?;
        for released_generation in &released_generations {
            self.profile_store
                .try_remove_generation(released_generation)
                .map_err(|error| profile_error(&error))?;
        }
        Ok(())
    }

    fn try_write_boot(
        &self,
        newest_generation: &str,
        newest_record: &BootRecord,
        preparations: &[BootPreparation],
        machine_generations: &[String],
        files_directory: &str,
    ) -> Result<(), Error> {
        let generation_count = machine_generations.len();
        let mut entries = Vec::new();
        for machine_generation_path in machine_generations.iter().rev() {
            let generation_preparations = preparations.iter().filter(|preparation| {
                preparation.flavor_generation.machine_generation() == machine_generation_path
            });
            for preparation in generation_preparations {
                let entry = self.try_install_boot_files(
                    preparation,
                    machine_generations,
                    generation_count,
                    files_directory,
                )?;
                entries.push(entry);
            }
        }
        self.synchronizer()
            .try_complete_program(newest_generation, "boot")?;
        let record_menu = newest_record.menu();
        let default_flavor = FlavorGeneration::try_from(newest_generation)?
            .flavor()
            .to_owned();
        let menu_parts = MenuParts {
            header: record_menu.header().to_owned(),
            entry_template: record_menu.entry_template().to_owned(),
            firmware: record_menu.maybe_firmware().map(MenuFirmware::from),
            group_template: record_menu.group_template().map(str::to_owned),
            selection_template: record_menu.selection_template().map(str::to_owned),
            default_flavor,
            entries,
        };
        let menu = Menu::from(menu_parts);
        let menu_text = menu.to_string();
        let menu_path = self.root.location_path(record_menu.path());
        self.file_system
            .try_write_text(&menu_path, &menu_text)
            .map_err(|error| file_system_error(&menu_path, &error))?;
        if let Some(firmware) = record_menu.maybe_firmware() {
            let copied_firmware_list_path = self.root.location_path(firmware.list_path());
            let firmware_list_text = menu.firmware_list().to_string();
            self.file_system
                .try_write_text(&copied_firmware_list_path, &firmware_list_text)
                .map_err(|error| file_system_error(&copied_firmware_list_path, &error))?;
        }
        if let Some(environment) = record_menu.environment() {
            let environment_path = self.root.location_path(environment.path());
            let environment_text = environment.try_compose_text("")?;
            self.file_system
                .try_write_text(&environment_path, &environment_text)
                .map_err(|error| file_system_error(&environment_path, &error))?;
        }
        self.synchronizer()
            .try_complete_program(newest_generation, "signature")
    }

    fn try_save_boot_directories(
        &self,
        directories: &[String],
        files_directory: &str,
    ) -> Result<(), Error> {
        for (position, directory) in directories.iter().enumerate() {
            let copied_directory = self.root.location_path(directory);
            let snapshot = boot_snapshot_path(position);
            let excluded_paths = excluded_boot_paths(directory, files_directory);
            self.file_system
                .try_mirror_directory(&copied_directory, &snapshot, &excluded_paths)
                .map_err(|error| file_system_error(&copied_directory, &error))?;
        }
        Ok(())
    }

    fn try_restore_boot_directories(
        &self,
        directories: &[String],
        files_directory: &str,
    ) -> Result<(), Error> {
        for (position, directory) in directories.iter().enumerate() {
            let copied_directory = self.root.location_path(directory);
            let snapshot = boot_snapshot_path(position);
            let excluded_paths = excluded_boot_paths(directory, files_directory);
            self.file_system
                .try_mirror_directory(&snapshot, &copied_directory, &excluded_paths)
                .map_err(|error| file_system_error(&copied_directory, &error))?;
        }
        Ok(())
    }

    fn restoration_error(
        &self,
        directories: &[String],
        files_directory: &str,
        error: Error,
    ) -> Error {
        match self.try_restore_boot_directories(directories, files_directory) {
            Ok(()) => error,
            Err(restoration) => Error::FileSystem {
                path: BOOT_SNAPSHOT_DIRECTORY.to_owned(),
                description: format!("restoration after {error} failed: {restoration}"),
            },
        }
    }

    fn try_settle_boot_space(
        &self,
        files: &Files,
        copied_files_directory: &str,
        machine_generations: &mut Vec<String>,
    ) -> Result<(Vec<BootPreparation>, Vec<String>), Error> {
        let copied_mount_point = self.root.location_path(files.mount_point());
        let retention = files
            .maybe_retention()
            .unwrap_or(machine_generations.len())
            .max(1);
        let mut growth_presence = !files.growths().is_empty();
        let mut released_generations = Vec::new();
        loop {
            let preparations = self.try_compose_boot_preparations(machine_generations)?;
            let present_names = self.try_read_boot_file_names(copied_files_directory)?;
            let stale_names = stale_boot_file_names(&preparations, &present_names);
            let stale_bytes = self.try_read_stale_bytes(copied_files_directory, &stale_names)?;
            let needed_bytes = self.try_read_needed_bytes(&preparations, &present_names)?;
            let available_bytes = self
                .file_system
                .try_read_available_bytes(&copied_mount_point)
                .map_err(|error| file_system_error(&copied_mount_point, &error))?;
            let parts = BootSpaceParts {
                needed_bytes,
                available_bytes,
                stale_bytes,
                growth_presence,
                releasable_count: machine_generations
                    .len()
                    .saturating_sub(retention.max(RETAINED_GENERATION_COUNT)),
            };
            match BootSpaceRule.decision(parts) {
                BootSpaceDecision::Sufficiency => return Ok((preparations, released_generations)),
                BootSpaceDecision::Removal => {
                    self.try_remove_boot_files(copied_files_directory, &stale_names)?;
                }
                BootSpaceDecision::Growth => {
                    growth_presence =
                        self.try_grow_boot_volume(files.growths(), &copied_mount_point)?;
                }
                BootSpaceDecision::Release => {
                    let oldest = machine_generations.remove(0);
                    released_generations.push(oldest);
                }
                BootSpaceDecision::Shortage {
                    needed_bytes,
                    available_bytes,
                } => {
                    return Err(Error::BootSpaceShortage {
                        needed_bytes,
                        available_bytes,
                    });
                }
            }
        }
    }

    fn try_compose_boot_preparations(
        &self,
        machine_generations: &[String],
    ) -> Result<Vec<BootPreparation>, Error> {
        let mut preparations = Vec::new();
        for machine_generation_path in machine_generations {
            let flavor_record = self.try_read_flavor_record(machine_generation_path)?;
            for flavor in flavor_record.menu_flavors() {
                let flavor_generation_parts = FlavorGenerationParts {
                    machine_generation: machine_generation_path.clone(),
                    flavor: flavor.to_owned(),
                };
                let flavor_generation = FlavorGeneration::from(flavor_generation_parts);
                let generation = flavor_generation.to_string();
                let path = record_path(&generation, "boot");
                let record = self
                    .record_reader
                    .try_read_boot_record(&path)
                    .map_err(|error| record_error(&path, &error))?;
                let store_directory = self.package_store.store_directory();
                let kernel_name = boot_file_name(store_directory, record.kernel());
                let initramfs_name = boot_file_name(store_directory, record.initramfs());
                preparations.push(BootPreparation {
                    flavor_generation,
                    record,
                    kernel_name,
                    initramfs_name,
                });
            }
        }
        Ok(preparations)
    }

    fn try_read_boot_file_names(&self, directory: &str) -> Result<Vec<String>, Error> {
        let presence = self
            .file_system
            .try_read_presence(directory)
            .map_err(|error| file_system_error(directory, &error))?;
        if presence == Presence::Absence {
            return Ok(Vec::new());
        }
        self.file_system
            .try_read_entry_names(directory)
            .map_err(|error| file_system_error(directory, &error))
    }

    fn try_read_needed_bytes(
        &self,
        preparations: &[BootPreparation],
        present_names: &[String],
    ) -> Result<u64, Error> {
        let mut counted = BTreeSet::new();
        let mut needed_bytes: u64 = 0;
        for preparation in preparations {
            let sources = [
                (&preparation.kernel_name, preparation.record.kernel()),
                (&preparation.initramfs_name, preparation.record.initramfs()),
            ];
            for (name, source) in sources {
                if present_names.contains(name) || !counted.insert(name.clone()) {
                    continue;
                }
                let size = self
                    .file_system
                    .try_read_size(source)
                    .map_err(|error| file_system_error(source, &error))?;
                needed_bytes = needed_bytes.saturating_add(size);
            }
        }
        Ok(needed_bytes)
    }

    fn try_read_stale_bytes(&self, directory: &str, names: &[String]) -> Result<u64, Error> {
        let mut stale_bytes: u64 = 0;
        for name in names {
            let path = format!("{directory}/{name}");
            let size = self
                .file_system
                .try_read_size(&path)
                .map_err(|error| file_system_error(&path, &error))?;
            stale_bytes = stale_bytes.saturating_add(size);
        }
        Ok(stale_bytes)
    }

    fn try_remove_boot_files(&self, directory: &str, names: &[String]) -> Result<(), Error> {
        for name in names {
            let path = format!("{directory}/{name}");
            self.file_system
                .try_remove_entry(&path)
                .map_err(|error| file_system_error(&path, &error))?;
        }
        Ok(())
    }

    fn try_grow_boot_volume(&self, programs: &[String], mount_point: &str) -> Result<bool, Error> {
        for program in programs {
            let growth = self
                .volume_growth
                .try_grow(program, mount_point)
                .map_err(|error| Error::VolumeGrowth {
                    program: program.clone(),
                    description: error.to_string(),
                })?;
            if growth == Growth::Enlargement {
                return Ok(true);
            }
        }
        Ok(false)
    }

    pub fn try_select_next(
        &self,
        flavor: &str,
        maybe_ordinal: Option<usize>,
    ) -> Result<String, Error> {
        let machine_generations = self
            .profile_store
            .try_list_generations()
            .map_err(|error| profile_error(&error))?;
        let generation_count = machine_generations.len();
        let ordinal = maybe_ordinal.unwrap_or(generation_count);
        let Some(machine_generation) = ordinal
            .checked_sub(1)
            .and_then(|position| machine_generations.get(position))
        else {
            return Err(Error::GenerationAbsence {
                ordinal,
                generation_count,
            });
        };
        let flavor_record = self.try_read_flavor_record(machine_generation)?;
        if !flavor_record.menu_flavors().contains(&flavor) {
            return Err(Error::FlavorAbsence {
                flavor: flavor.to_owned(),
                ordinal,
            });
        }
        let newest_generation = machine_generations
            .last()
            .map_or(machine_generation, |newest| newest);
        let newest_flavor_record = self.try_read_flavor_record(newest_generation)?;
        if newest_flavor_record.menu_flavors().contains(&flavor) {
            let flavor_parts = FlavorGenerationParts {
                machine_generation: newest_generation.clone(),
                flavor: flavor.to_owned(),
            };
            let flavor_generation = FlavorGeneration::from(flavor_parts).to_string();
            let flavor_record_path = record_path(&flavor_generation, "boot");
            let flavor_boot_record = self
                .record_reader
                .try_read_boot_record(&flavor_record_path)
                .map_err(|error| record_error(&flavor_record_path, &error))?;
            if let Some(selection) = flavor_boot_record.maybe_firmware_selection() {
                let arguments = vec![ordinal.to_string()];
                self.program_runner
                    .try_complete_program(selection, &arguments)
                    .map_err(|error| Error::Program {
                        path: selection.to_owned(),
                        description: error.to_string(),
                    })?;
                return Ok(format!("{flavor} through the firmware"));
            }
        }
        let parts = FlavorGenerationParts {
            machine_generation: newest_generation.clone(),
            flavor: newest_flavor_record.default_flavor().to_owned(),
        };
        let record_path_text = record_path(&FlavorGeneration::from(parts).to_string(), "boot");
        let record = self
            .record_reader
            .try_read_boot_record(&record_path_text)
            .map_err(|error| record_error(&record_path_text, &error))?;
        let Some(environment) = record.menu().environment() else {
            return Err(Error::EnvironmentAbsence);
        };
        let path = entry_path(flavor, ordinal);
        let environment_path = self.root.location_path(environment.path());
        let environment_text = environment.try_compose_text(&path)?;
        self.file_system
            .try_write_text(&environment_path, &environment_text)
            .map_err(|error| file_system_error(&environment_path, &error))?;
        Ok(path)
    }

    pub fn try_switch(&self, machine_generation: &str) -> Result<Cost, Error> {
        let flavor_generation = self.try_select_flavor_generation(machine_generation)?;
        let generation = flavor_generation.to_string();
        let synchronizer = self.synchronizer();
        let cost = synchronizer.try_read_change_cost(&generation)?;
        if cost > Cost::Activation {
            return Err(Error::CostExcess {
                cost: cost.to_string(),
            });
        }
        self.try_install_hierarchy(machine_generation)?;
        self.try_activate_on(&generation, ActivationOccasion::Switch)?;
        self.try_boot(machine_generation)?;
        synchronizer.try_complete_program(&generation, "switch")?;
        Ok(cost)
    }

    pub fn try_read_change_cost(&self, machine_generation: &str) -> Result<Cost, Error> {
        let flavor_generation = self.try_select_flavor_generation(machine_generation)?;
        let generation = flavor_generation.to_string();
        self.synchronizer().try_read_change_cost(&generation)
    }

    pub fn try_roll_back(&self) -> Result<Cost, Error> {
        let synchronizer = self.synchronizer();
        let current = synchronizer.try_read_current_generation()?;
        let CurrentGeneration::Presence { path } = current else {
            return Err(Error::PreviousGenerationAbsence);
        };
        let flavor_generation = FlavorGeneration::try_from(path.as_str())?;
        let machine_generation = flavor_generation.machine_generation();
        let previous_generation = synchronizer.try_find_previous_generation(machine_generation)?;
        self.try_switch(&previous_generation)
    }

    fn synchronizer(&self) -> Synchronizer<'_, C> {
        let parts = SynchronizerParts {
            file_system: &self.file_system,
            record_reader: &self.record_reader,
            state_store: &self.state_store,
            profile_store: &self.profile_store,
            program_runner: &self.program_runner,
            package_store: &self.package_store,
            hash_function: &self.hash_function,
            activity_log: &self.activity_log,
        };
        Synchronizer::from(parts)
    }

    fn try_read_flavor_record(&self, machine_generation: &str) -> Result<FlavorRecord, Error> {
        let path = record_path(&self.try_read_record_root(machine_generation)?, "flavors");
        self.record_reader
            .try_read_flavor_record(&path)
            .map_err(|error| record_error(&path, &error))
    }

    fn try_select_flavor_generation(
        &self,
        machine_generation: &str,
    ) -> Result<FlavorGeneration, Error> {
        let flavor_record = self.try_read_flavor_record(machine_generation)?;
        let current = self.synchronizer().try_read_current_generation()?;
        let flavor = match &current {
            CurrentGeneration::Absence => flavor_record.default_flavor(),
            CurrentGeneration::Presence { path } => {
                let current_flavor = base_name(path);
                flavor_record.select_flavor(current_flavor)
            }
        };
        let parts = FlavorGenerationParts {
            machine_generation: machine_generation.to_owned(),
            flavor: flavor.to_owned(),
        };
        Ok(FlavorGeneration::from(parts))
    }

    fn try_install_boot_files(
        &self,
        preparation: &BootPreparation,
        machine_generations: &[String],
        generation_count: usize,
        files_directory: &str,
    ) -> Result<BootEntry, Error> {
        let flavor_generation = &preparation.flavor_generation;
        let record = &preparation.record;
        let generation = flavor_generation.to_string();
        let flavor = flavor_generation.flavor();
        let kernel_path = format!("{files_directory}/{}", preparation.kernel_name);
        let initramfs_path = format!("{files_directory}/{}", preparation.initramfs_name);
        let copied_kernel_path = self.root.location_path(&kernel_path);
        let copied_initramfs_path = self.root.location_path(&initramfs_path);
        self.file_system
            .try_copy_file(record.kernel(), &copied_kernel_path)
            .map_err(|error| file_system_error(&copied_kernel_path, &error))?;
        self.file_system
            .try_copy_file(record.initramfs(), &copied_initramfs_path)
            .map_err(|error| file_system_error(&copied_initramfs_path, &error))?;
        let mount_point = record.files().mount_point();
        let position = machine_generations
            .iter()
            .position(|machine_generation| {
                machine_generation == flavor_generation.machine_generation()
            })
            .unwrap_or(0);
        let ordinal = position + 1;
        let title = if ordinal == generation_count {
            format!("cymenixos {ordinal} {flavor}")
        } else {
            format!("cymenixos {ordinal} of {generation_count} {flavor}")
        };
        let mut parameters = record.parameters().to_vec();
        let activation_root = self
            .try_read_root_locations()?
            .maybe_hierarchy_path(&generation)
            .unwrap_or_else(|| generation.clone());
        let init_parameter = format!("init={activation_root}/activation");
        parameters.push(init_parameter);
        if let Ok(Some(tree)) = self.try_read_flavor_tree(&generation) {
            parameters.push(format!("{TREE_PARAMETER}={tree}"));
        }
        let parts = BootEntryParts {
            title,
            flavor: flavor.to_owned(),
            ordinal,
            kernel: menu_relative_path(&kernel_path, mount_point),
            initramfs: menu_relative_path(&initramfs_path, mount_point),
            parameters,
        };
        Ok(BootEntry::from(parts))
    }

    fn try_allocate(
        &self,
        generation: &str,
        previous_allocation: Allocation,
    ) -> Result<(Vec<Account>, BTreeSet<String>, Allocation), Error> {
        let record_root = self.try_read_record_root(generation)?;
        let path = record_path(&record_root, "accounts");
        let accounts = self
            .record_reader
            .try_read_accounts(&path)
            .map_err(|error| record_error(&path, &error))?;
        let mut account_names = Vec::new();
        let mut service_account_names = Vec::new();
        let mut fixed_identifiers = BTreeMap::new();
        for account in &accounts {
            let account_name = account.name().to_owned();
            match account.identifier_source() {
                IdentifierSource::Allocation => account_names.push(account_name),
                IdentifierSource::ServiceAllocation => service_account_names.push(account_name),
                IdentifierSource::Fixed { identifier } => {
                    fixed_identifiers.insert(account_name, identifier);
                }
            }
        }
        let groups_path = record_path(&record_root, "groups");
        let declared_group_names = self
            .record_reader
            .try_read_group_names(&groups_path)
            .map_err(|error| record_error(&groups_path, &error))?;
        let named_accounts: BTreeSet<&str> = accounts.iter().map(Account::name).collect();
        let group_names: BTreeSet<String> = accounts
            .iter()
            .flat_map(Account::group_names)
            .chain(&declared_group_names)
            .filter(|group_name| !named_accounts.contains(group_name.as_str()))
            .cloned()
            .collect();
        let allocation_parts = AllocationParts {
            previous_allocation: previous_allocation.into(),
            account_names,
            service_account_names,
            group_names: group_names.iter().cloned().collect(),
            fixed_identifiers,
        };
        let allocation = allocation::Allocation::try_from(allocation_parts)
            .map(Allocation::from)
            .map_err(|error| Error::AccountAllocation {
                description: error.to_string(),
            })?;
        Ok((accounts, group_names, allocation))
    }

    pub fn try_read_home_owners(&self, machine_generation: &str) -> Result<Vec<HomeOwner>, Error> {
        let flavor_record = self.try_read_flavor_record(machine_generation)?;
        let flavor_generation = FlavorGeneration::from(FlavorGenerationParts {
            machine_generation: machine_generation.to_owned(),
            flavor: flavor_record.default_flavor().to_owned(),
        })
        .to_string();
        let (accounts, _, allocation) =
            self.try_allocate(&flavor_generation, Allocation::default())?;
        let mut owners = Vec::new();
        for account in &accounts {
            let name = account.name();
            let identifier =
                allocation
                    .maybe_identifier(name)
                    .ok_or_else(|| Error::IdentifierAbsence {
                        account_name: name.to_owned(),
                    })?;
            owners.push(HomeOwner {
                home: account.home().to_owned(),
                identifier,
            });
        }
        Ok(owners)
    }

    fn try_realize_accounts(&self, generation: &str) -> Result<(), Error> {
        let previous_allocation = self
            .state_store
            .try_read_allocation()
            .map_err(|error| state_error(&error))?;
        let (accounts, group_names, allocation) =
            self.try_allocate(generation, previous_allocation)?;
        let mut database_accounts = Vec::new();
        for account in &accounts {
            let database_account = self.try_realize_account(account, &allocation)?;
            database_accounts.push(database_account);
        }
        let database_groups = try_realize_groups(&accounts, &group_names, &allocation)?;
        self.account_database
            .try_write_accounts(&database_accounts, &database_groups)
            .map_err(|error| Error::AccountDatabase {
                description: error.to_string(),
            })?;
        self.state_store
            .try_write_allocation(&allocation)
            .map_err(|error| state_error(&error))
    }

    fn try_realize_account(
        &self,
        account: &Account,
        allocation: &Allocation,
    ) -> Result<DatabaseAccount, Error> {
        let name = account.name();
        let identifier =
            allocation
                .maybe_identifier(name)
                .ok_or_else(|| Error::IdentifierAbsence {
                    account_name: name.to_owned(),
                })?;
        let password_hash = match account.password_source() {
            PasswordSource::Lock => None,
            PasswordSource::HashFile { path } => {
                let text = self
                    .file_system
                    .try_read_text(path)
                    .map_err(|error| file_system_error(path, &error))?;
                let hash = text.trim().to_owned();
                Some(hash)
            }
        };
        let kind = match account.identifier_source() {
            IdentifierSource::ServiceAllocation => AccountKind::Service,
            IdentifierSource::Allocation | IdentifierSource::Fixed { .. } => AccountKind::Account,
        };
        let parts = DatabaseAccountParts {
            kind,
            name: name.to_owned(),
            identifier,
            home: account.home().to_owned(),
            shell: account.shell().to_owned(),
            password_hash,
        };
        Ok(DatabaseAccount::from(parts))
    }
}

fn try_realize_groups(
    accounts: &[Account],
    group_names: &BTreeSet<String>,
    allocation: &Allocation,
) -> Result<Vec<DatabaseGroup>, Error> {
    let account_group_names = accounts.iter().map(|account| account.name().to_owned());
    let mut groups = Vec::new();
    for name in account_group_names.chain(group_names.iter().cloned()) {
        let identifier =
            allocation
                .maybe_identifier(&name)
                .ok_or_else(|| Error::IdentifierAbsence {
                    account_name: name.clone(),
                })?;
        let member_names = accounts
            .iter()
            .filter(|account| account.group_names().contains(&name))
            .map(|account| account.name().to_owned())
            .collect();
        let parts = DatabaseGroupParts {
            name,
            identifier,
            member_names,
        };
        groups.push(DatabaseGroup::from(parts));
    }
    Ok(groups)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::entry::Entry;
    use crate::entry::content::Content;
    use crate::package::digest::PackageDigest;
    use crate::package::location::PackageLocation;
    use crate::package::location::PackageLocationParts;
    use crate::package::locations::PackageLocations;

    use crate::boot::record::BootRecord;
    use crate::boot::record::files::Files;
    use crate::boot::record::files::parts::FilesParts;
    use crate::boot::record::menu::Menu as RecordMenu;
    use crate::boot::record::menu::firmware::Firmware;
    use crate::boot::record::menu::firmware::parts::FirmwareParts;
    use crate::boot::record::menu::parts::MenuParts as RecordMenuParts;
    use crate::boot::record::parts::BootRecordParts;
    use crate::fixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::record_reader::RecordReaderFixture;

    #[test]
    fn an_activation_writes_the_group_of_every_account_every_declared_group_and_every_group_of_a_membership()
     {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let groups = transition.account_database.groups();
        let account_group = DatabaseGroup::from(DatabaseGroupParts {
            name: "clemens".to_owned(),
            identifier: 1000,
            member_names: Vec::new(),
        });
        let input = DatabaseGroup::from(DatabaseGroupParts {
            name: "input".to_owned(),
            identifier: 999,
            member_names: Vec::new(),
        });
        let wheel = DatabaseGroup::from(DatabaseGroupParts {
            name: "wheel".to_owned(),
            identifier: 998,
            member_names: vec!["clemens".to_owned()],
        });
        assert_eq!(outcome, Ok(()));
        assert_eq!(groups, vec![account_group, input, wheel]);
    }

    #[test]
    fn an_activation_of_a_location_in_the_hierarchy_marks_the_generation_of_the_store()
    -> Result<(), Error> {
        let generation = "/nix/store/a-generation";
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "generation".to_owned(),
        });
        let path = location.path();
        let mut records = fixture::records_factory(generation, "a");
        records.insert_generation(&path, "a");
        let transition = fixture::transition_factory(records);
        let locations = PackageLocations::from(BTreeMap::from([(generation.to_owned(), location)]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;

        transition
            .file_system
            .insert_entry_names(&format!("{path}/bin"), &["env", "sh"]);

        let outcome = transition.try_activate_location(&path);

        let current = transition.state_store.maybe_current_generation();
        assert_eq!(outcome, Ok(generation.to_owned()));
        assert_eq!(current.as_deref(), Some(generation));
        Ok(())
    }

    #[test]
    fn an_activation_writes_the_entries_realizes_the_accounts_and_marks_the_generation() {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let entries = transition.file_system.entries();
        let accounts = transition.account_database.accounts();
        let current = transition.state_store.maybe_current_generation();
        let hostname = fixture::link_factory("/etc/hostname", "/nix/store/a-generation/hostname");
        assert_eq!(outcome, Ok(()));
        assert_eq!(entries.get("/etc/hostname"), Some(&hostname));
        assert_eq!(
            accounts.first().map(DatabaseAccount::identifier),
            Some(1000)
        );
        assert_eq!(
            accounts
                .first()
                .and_then(DatabaseAccount::maybe_password_hash),
            Some("$y$hash")
        );
        assert_eq!(current.as_deref(), Some("/nix/store/a-generation"));
    }

    #[test]
    fn an_entry_below_the_home_of_an_account_is_written_with_the_rights_of_that_account() {
        let mut records = fixture::records_factory("/nix/store/a-generation", "a");
        records.insert_entries(
            "/nix/store/a-generation/configuration",
            vec![
                fixture::link_factory("/etc/hostname", "/nix/store/a-generation/hostname"),
                fixture::link_factory("/home/clemens/.config/kitty.conf", "/nix/store/a-kitty"),
            ],
        );
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let operations = transition.file_system.operations();
        assert_eq!(outcome, Ok(()));
        assert!(operations.contains(&"write /etc/hostname".to_owned()));
        assert!(
            operations.contains(&"location as 1000 /home/clemens/.config/kitty.conf".to_owned())
        );
        assert!(!operations.contains(&"write /home/clemens/.config/kitty.conf".to_owned()));
    }

    #[test]
    fn the_rights_of_a_tree_copy_a_privileged_file_and_write_a_home_as_its_account()
    -> Result<(), Error> {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let generation = "/nix/store/b-generation/flavors/desktop";
        let privileged_file = Entry::from(EntryParts {
            path: "/usr/bin/mount".to_owned(),
            content: Content::File {
                source: "/nix/store/b-mount/bin/mount".to_owned(),
                mode: crate::entry::mode::Mode::from(0o4755),
                capabilities: None,
            },
        });
        records.insert_entries(
            &format!("{generation}/configuration"),
            vec![
                fixture::link_factory("/etc/hostname", "/nix/store/b-generation/hostname"),
                privileged_file,
                fixture::link_factory("/home/clemens/.config/kitty.conf", "/nix/store/b-kitty"),
            ],
        );
        let transition = fixture::transition_factory(records);
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "desktop".to_owned(),
        });
        let tree = location.path();
        let locations =
            PackageLocations::from(BTreeMap::from([(format!("{generation}/tree"), location)]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;
        transition.file_system.insert_entry(Entry::from(EntryParts {
            path: tree.clone(),
            content: Content::Directory {
                mode: crate::entry::mode::Mode::from(0o755),
            },
        }));

        transition.try_set_hierarchy_rights("/nix/store/b-generation")?;

        let operations = transition.file_system.operations();
        assert!(operations.contains(&format!("remove {tree}/usr/bin/mount")));
        assert!(operations.contains(&format!("write {tree}/usr/bin/mount")));
        assert!(operations.contains(&format!(
            "remove as 1000 {tree}/home/clemens/.config/kitty.conf"
        )));
        assert!(operations.contains(&format!(
            "location as 1000 {tree}/home/clemens/.config/kitty.conf"
        )));
        assert!(!operations.contains(&format!("write {tree}/etc/hostname")));
        Ok(())
    }

    #[test]
    fn a_start_on_the_tree_of_its_flavor_writes_only_the_entries_a_mount_hides() -> Result<(), Error>
    {
        let mut records = fixture::records_factory("/nix/store/a-generation", "a");
        records.insert_entries(
            "/nix/store/a-generation/configuration",
            vec![
                fixture::link_factory("/etc/hostname", "/nix/store/a-generation/hostname"),
                fixture::link_factory("/home/clemens/.config/kitty.conf", "/nix/store/a-kitty"),
            ],
        );
        let transition = fixture::transition_factory(records);
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "desktop".to_owned(),
        });
        let tree = location.path();
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-generation/tree".to_owned(),
            location,
        )]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;
        transition.file_system.insert_entry(Entry::from(EntryParts {
            path: tree.clone(),
            content: Content::Directory {
                mode: crate::entry::mode::Mode::from(0o755),
            },
        }));
        transition
            .file_system
            .insert_entry(fixture::link_factory("/etc/hostname", "/etc/other"));
        transition.state_store.insert_mounted_tree(&tree);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let operations = transition.file_system.operations();
        assert_eq!(outcome, Ok(()));
        assert!(
            operations.contains(&"location as 1000 /home/clemens/.config/kitty.conf".to_owned())
        );
        assert!(!operations.contains(&"write /etc/hostname".to_owned()));
        assert_eq!(
            transition.state_store.maybe_current_generation().as_deref(),
            Some("/nix/store/a-generation")
        );
        Ok(())
    }

    #[test]
    fn a_start_of_a_generation_in_the_hierarchy_reads_it_there_and_writes_no_package()
    -> Result<(), Error> {
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "a-generation".to_owned(),
        });
        let location_path = location.path();
        let padded_path = location_path.replacen("/usr/lib/", "/usr/lib///", 1);
        let mut records = fixture::records_factory(&location_path, "a");
        records.insert_entries(
            &format!("{location_path}/configuration"),
            vec![
                fixture::link_factory("/etc/hostname", &format!("{padded_path}/hostname")),
                fixture::mirror_factory("/usr/bin", &format!("{location_path}/bin")),
            ],
        );
        let transition = fixture::transition_factory(records);
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-generation".to_owned(),
            location,
        )]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;
        transition
            .file_system
            .insert_entry_names(&format!("{location_path}/bin"), &["env", "sh"]);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let entries = transition.file_system.entries();
        assert_eq!(outcome, Ok(()));
        assert_eq!(transition.file_system.package_files(), Vec::new());
        assert_eq!(
            entries.get("/etc/hostname").map(Entry::content),
            Some(&Content::Link {
                target: format!("{location_path}/hostname"),
            })
        );
        assert!(entries.contains_key("/usr/bin/env"));
        assert_eq!(
            transition.state_store.maybe_current_generation().as_deref(),
            Some("/nix/store/a-generation")
        );
        Ok(())
    }

    #[test]
    fn the_location_of_a_generation_is_its_directory_in_the_hierarchy() -> Result<(), Error> {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "generation".to_owned(),
        });
        let location_path = location.path();
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-generation".to_owned(),
            location,
        )]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;

        let known_location = transition.try_read_hierarchy_location("/nix/store/a-generation");
        let foreign_location = transition.try_read_hierarchy_location("/nix/store/b-generation");

        assert_eq!(known_location, Ok(location_path));
        assert_eq!(
            foreign_location,
            Err(Error::PackageLocation {
                description: "package: /nix/store/b-generation has no location in the hierarchy"
                    .to_owned(),
            })
        );
        Ok(())
    }

    #[test]
    fn a_start_protects_the_store_against_every_write() {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        assert_eq!(outcome, Ok(()));
        assert_eq!(transition.package_store.store_protections(), 1);
    }

    #[test]
    fn a_start_on_another_tree_writes_every_entry() {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);
        transition
            .state_store
            .insert_mounted_tree("/usr/lib/00000000000000000000000000000000-other");

        let outcome = transition.try_activate("/nix/store/a-generation");

        assert_eq!(outcome, Ok(()));
        assert!(
            transition
                .file_system
                .entries()
                .contains_key("/usr/bin/env")
        );
    }

    #[test]
    fn an_activation_expands_every_mirror_and_records_the_expansion() {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let entries = transition.file_system.entries();
        let managed_entries = transition.state_store.managed_entries();
        let env = fixture::link_factory("/usr/bin/env", "/nix/store/a-generation/bin/env");
        assert_eq!(outcome, Ok(()));
        assert_eq!(entries.get("/usr/bin/env"), Some(&env));
        assert!(managed_entries.contains(&env));
        assert!(
            managed_entries
                .iter()
                .all(|entry| !matches!(entry.content(), Content::Mirror { .. }))
        );
    }

    #[test]
    fn an_activation_expands_a_mirror_into_a_nested_mirror_below_an_explicit_entry() {
        let mut records = fixture::records_factory("/nix/store/a-generation", "a");
        let entries = vec![
            fixture::mirror_factory("/usr/lib", "/nix/store/a-lib"),
            fixture::file_factory("/usr/lib/polkit-1/helper", "/nix/store/b-polkit/helper"),
        ];
        records.insert_entries("/nix/store/a-generation/configuration", entries);
        let transition = fixture::transition_factory(records);
        transition
            .file_system
            .insert_entry_names("/nix/store/a-lib", &["libc.so.6", "polkit-1"]);
        transition
            .file_system
            .insert_entry_names("/nix/store/a-lib/polkit-1", &["helper", "polkitd"]);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let entries = transition.file_system.entries();
        let paths: Vec<&str> = entries.keys().map(String::as_str).collect();
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            paths,
            vec![
                "/usr/lib",
                "/usr/lib/libc.so.6",
                "/usr/lib/polkit-1",
                "/usr/lib/polkit-1/helper",
                "/usr/lib/polkit-1/polkitd",
            ]
        );
        assert!(matches!(
            entries.get("/usr/lib/polkit-1/helper").map(Entry::content),
            Some(Content::File { .. })
        ));
    }

    #[test]
    fn an_activation_replaces_a_managed_path_changed_by_hand() {
        let records = fixture::records_factory("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let previous_hostname =
            fixture::link_factory("/etc/hostname", "/nix/store/a-generation/hostname");
        transition.state_store.push_managed_entry(previous_hostname);
        transition
            .file_system
            .insert_text("/etc/hostname", "edited");

        let outcome = transition.try_activate("/nix/store/b-generation");

        let entries = transition.file_system.entries();
        let hostname = fixture::link_factory("/etc/hostname", "/nix/store/b-generation/hostname");
        assert_eq!(outcome, Ok(()));
        assert_eq!(entries.get("/etc/hostname"), Some(&hostname));
    }

    #[test]
    fn an_activation_removes_a_file_the_generation_no_longer_states_and_retains_a_directory() {
        let records = fixture::records_factory("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let motd = fixture::file_factory("/etc/motd", "/nix/store/a-motd");
        let old_directory = fixture::directory_factory("/var/lib/old");
        transition.state_store.push_managed_entry(motd);
        transition.state_store.push_managed_entry(old_directory);
        transition.file_system.insert_text("/etc/motd", "edited");

        let outcome = transition.try_activate("/nix/store/b-generation");

        let operations = transition.file_system.operations();
        assert_eq!(outcome, Ok(()));
        assert!(operations.contains(&"remove /etc/motd".to_owned()));
        assert!(!operations.contains(&"remove /var/lib/old".to_owned()));
    }

    #[test]
    fn an_activation_removes_before_it_writes_and_writes_parents_first() {
        let records = fixture::records_factory("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let motd = fixture::file_factory("/etc/motd", "/nix/store/a-motd");
        transition.state_store.push_managed_entry(motd);

        let outcome = transition.try_activate("/nix/store/b-generation");

        let operations = transition.file_system.operations();
        let expectation = vec![
            "remove /etc/motd",
            "write /etc/hostname",
            "write /root",
            "write /usr/bin",
            "write /usr/bin/env",
            "write /usr/bin/sh",
        ];
        assert_eq!(outcome, Ok(()));
        assert_eq!(operations, expectation);
    }

    #[test]
    fn an_activation_of_a_link_already_present_writes_nothing_for_it() {
        let records = fixture::records_factory("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let hostname = fixture::link_factory("/etc/hostname", "/nix/store/b-generation/hostname");
        transition.file_system.insert_entry(hostname);

        let outcome = transition.try_activate("/nix/store/b-generation");

        let operations = transition.file_system.operations();
        assert_eq!(outcome, Ok(()));
        assert!(!operations.contains(&"write /etc/hostname".to_owned()));
    }

    #[test]
    fn a_boot_writes_an_entry_for_every_flavor_of_every_generation_newest_first() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);

        let first = transition.try_boot("/nix/store/a-generation");
        let second = transition.try_boot("/nix/store/b-generation");

        let texts = transition.file_system.texts();
        let expectation = concat!(
            "set timeout=1\n",
            "entry cymenixos 2 desktop /boot/cymenixos/files/b-generation-flavors-desktop-kernel init=/nix/store/b-generation/flavors/desktop/activation\n",
            "entry cymenixos 2 gaming /boot/cymenixos/files/b-generation-flavors-gaming-kernel init=/nix/store/b-generation/flavors/gaming/activation\n",
            "entry cymenixos 1 of 2 desktop /boot/cymenixos/files/a-generation-flavors-desktop-kernel init=/nix/store/a-generation/flavors/desktop/activation\n",
            "entry cymenixos 1 of 2 gaming /boot/cymenixos/files/a-generation-flavors-gaming-kernel init=/nix/store/a-generation/flavors/gaming/activation\n",
        );
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(
            texts.get("/boot/grub/grub.cfg").map(String::as_str),
            Some(expectation)
        );
    }

    #[test]
    fn a_boot_installs_the_kernel_and_the_initramfs_of_every_flavor_named_by_its_path_in_the_store()
    {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let copies = transition.file_system.copies();
        let expectation = vec![
            "/nix/store/a-generation/flavors/desktop/kernel /boot/cymenixos/files/a-generation-flavors-desktop-kernel",
            "/nix/store/a-generation/flavors/desktop/initramfs /boot/cymenixos/files/a-generation-flavors-desktop-initramfs",
            "/nix/store/a-generation/flavors/gaming/kernel /boot/cymenixos/files/a-generation-flavors-gaming-kernel",
            "/nix/store/a-generation/flavors/gaming/initramfs /boot/cymenixos/files/a-generation-flavors-gaming-initramfs",
        ];
        assert_eq!(outcome, Ok(()));
        assert_eq!(copies, expectation);
    }

    #[test]
    fn an_installation_hands_the_locations_of_the_packages_to_its_root() -> Result<(), Error> {
        let records = RecordReaderFixture::default();
        let transition = fixture::rooted_transition_factory(records, MachineRoot::Running);
        transition
            .file_system
            .insert_text("/var/lib/cymenixos/packages.json", "{\"locations\":{}}");

        transition.try_hand_package_locations("/mnt")?;

        assert_eq!(
            transition
                .file_system
                .texts()
                .get("/mnt/var/lib/cymenixos/packages.json")
                .map(String::as_str),
            Some("{\"locations\":{}}")
        );
        Ok(())
    }

    #[test]
    fn an_installation_writes_the_hierarchy_with_the_command_of_the_generation_in_its_root()
    -> Result<(), Error> {
        let records = RecordReaderFixture::default();
        let transition = fixture::rooted_transition_factory(records, MachineRoot::Running);

        transition.try_write_rooted_hierarchy("/nix/store/a-generation")?;

        assert_eq!(
            transition.program_runner.programs(),
            vec![
                "/nix/store/a-generation/cymenixos/bin/cymenixos hierarchy /nix/store/a-generation"
                    .to_owned()
            ]
        );
        Ok(())
    }

    #[test]
    fn a_start_replaces_itself_with_the_start_of_the_current_generation_in_usr_lib()
    -> Result<(), Error> {
        let records = RecordReaderFixture::default();
        let transition = fixture::rooted_transition_factory(records, MachineRoot::Running);
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "generation".to_owned(),
        });
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-generation".to_owned(),
            location,
        )]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;
        transition
            .state_store
            .try_mark_current_generation("/nix/store/a-generation/flavors/desktop")
            .map_err(|error| state_error(&error))?;

        let outcome = transition.try_start();

        assert!(outcome.is_err());
        assert_eq!(
            transition.program_runner.programs(),
            vec![
                "/usr/lib/00000000000000000000000000000000-generation/flavors/desktop/start"
                    .to_owned(),
                "/nix/store/a-generation/flavors/desktop/start".to_owned(),
            ]
        );
        Ok(())
    }

    #[test]
    fn a_boot_starts_the_activation_and_its_programs_from_the_hierarchy() -> Result<(), Error> {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let maybe_path = Some("/mnt".to_owned());
        let root = MachineRoot::from(maybe_path);
        let transition = fixture::rooted_transition_factory(records, root);
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "generation".to_owned(),
        });
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-generation".to_owned(),
            location,
        )]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;

        transition.try_boot("/nix/store/a-generation")?;

        let menu = transition
            .file_system
            .texts()
            .get("/mnt/boot/grub/grub.cfg")
            .cloned();
        let location_path = "/usr/lib/00000000000000000000000000000000-generation";
        assert_eq!(
            menu,
            Some(
                "set timeout=1\n\
                 entry cymenixos 1 desktop /boot/cymenixos/files/a-generation-flavors-desktop-kernel init=/usr/lib/00000000000000000000000000000000-generation/flavors/desktop/activation\n\
                 entry cymenixos 1 gaming /boot/cymenixos/files/a-generation-flavors-gaming-kernel init=/usr/lib/00000000000000000000000000000000-generation/flavors/gaming/activation\n"
                    .to_owned()
            )
        );
        assert_eq!(
            transition.program_runner.programs(),
            vec![
                format!("{location_path}/flavors/desktop/boot"),
                format!("{location_path}/flavors/desktop/signature"),
            ]
        );
        Ok(())
    }

    #[test]
    fn a_boot_below_a_root_names_the_tree_of_a_flavor_that_exists_below_that_root()
    -> Result<(), Error> {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let maybe_path = Some("/mnt".to_owned());
        let root = MachineRoot::from(maybe_path);
        let transition = fixture::rooted_transition_factory(records, root);
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "desktop".to_owned(),
        });
        let tree = location.path();
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-generation/flavors/desktop/tree".to_owned(),
            location,
        )]));
        transition
            .state_store
            .try_write_package_locations(&locations)
            .map_err(|error| state_error(&error))?;
        transition.file_system.insert_entry(Entry::from(EntryParts {
            path: format!("/mnt{tree}"),
            content: Content::Directory {
                mode: crate::entry::mode::Mode::from(0o755),
            },
        }));

        transition.try_boot("/nix/store/a-generation")?;

        let menu = transition
            .file_system
            .texts()
            .get("/mnt/boot/grub/grub.cfg")
            .cloned()
            .unwrap_or_default();
        assert!(menu.contains(&format!(
            "init=/nix/store/a-generation/flavors/desktop/activation cymenixos.tree={tree}\n"
        )));
        Ok(())
    }

    #[test]
    fn a_boot_below_a_root_writes_the_boot_files_and_the_menu_below_that_root() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let maybe_path = Some("/mnt".to_owned());
        let root = MachineRoot::from(maybe_path);
        let transition = fixture::rooted_transition_factory(records, root);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let copies = transition.file_system.copies();
        let texts = transition.file_system.texts();
        let copy_expectation = vec![
            "/nix/store/a-generation/flavors/desktop/kernel /mnt/boot/cymenixos/files/a-generation-flavors-desktop-kernel",
            "/nix/store/a-generation/flavors/desktop/initramfs /mnt/boot/cymenixos/files/a-generation-flavors-desktop-initramfs",
            "/nix/store/a-generation/flavors/gaming/kernel /mnt/boot/cymenixos/files/a-generation-flavors-gaming-kernel",
            "/nix/store/a-generation/flavors/gaming/initramfs /mnt/boot/cymenixos/files/a-generation-flavors-gaming-initramfs",
        ];
        let menu_expectation = concat!(
            "set timeout=1\n",
            "entry cymenixos 1 desktop /boot/cymenixos/files/a-generation-flavors-desktop-kernel init=/nix/store/a-generation/flavors/desktop/activation\n",
            "entry cymenixos 1 gaming /boot/cymenixos/files/a-generation-flavors-gaming-kernel init=/nix/store/a-generation/flavors/gaming/activation\n",
        );
        assert_eq!(outcome, Ok(()));
        assert_eq!(copies, copy_expectation);
        assert_eq!(
            texts.get("/mnt/boot/grub/grub.cfg").map(String::as_str),
            Some(menu_expectation)
        );
    }

    #[test]
    fn a_next_start_of_a_flavor_the_firmware_starts_follows_the_selection_of_its_entry() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let selection = "/nix/store/c-selection/bin/firmware-selection-gaming";
        let gaming_record =
            fixture::firmware_record_factory("/nix/store/a-generation/flavors/gaming", selection);
        records.insert_boot_record("/nix/store/a-generation/flavors/gaming/boot", gaming_record);
        let transition = fixture::transition_factory(records);
        let addition = transition
            .profile_store
            .try_add_generation("/nix/store/a-generation");

        let outcome = transition.try_select_next("gaming", None);

        let programs = transition.program_runner.programs();
        assert_eq!(addition, Ok(()));
        assert_eq!(outcome, Ok("gaming through the firmware".to_owned()));
        assert_eq!(programs, vec![format!("{selection} 1")]);
    }

    #[test]
    fn a_next_start_of_an_older_generation_of_a_flavor_the_firmware_starts_follows_the_selection_with_its_ordinal()
     {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let selection = "/nix/store/c-selection/bin/firmware-selection-gaming";
        let gaming_record =
            fixture::firmware_record_factory("/nix/store/b-generation/flavors/gaming", selection);
        records.insert_boot_record("/nix/store/b-generation/flavors/gaming/boot", gaming_record);
        let transition = fixture::transition_factory(records);
        let first_addition = transition
            .profile_store
            .try_add_generation("/nix/store/a-generation");
        let second_addition = transition
            .profile_store
            .try_add_generation("/nix/store/b-generation");

        let outcome = transition.try_select_next("gaming", Some(1));

        let programs = transition.program_runner.programs();
        assert_eq!(first_addition, Ok(()));
        assert_eq!(second_addition, Ok(()));
        assert_eq!(outcome, Ok("gaming through the firmware".to_owned()));
        assert_eq!(programs, vec![format!("{selection} 1")]);
    }

    #[test]
    fn a_next_start_of_a_generation_the_menu_does_not_list_is_an_error_for_a_flavor_the_firmware_starts()
     {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let selection = "/nix/store/c-selection/bin/firmware-selection-gaming";
        let gaming_record =
            fixture::firmware_record_factory("/nix/store/a-generation/flavors/gaming", selection);
        records.insert_boot_record("/nix/store/a-generation/flavors/gaming/boot", gaming_record);
        let transition = fixture::transition_factory(records);
        let addition = transition
            .profile_store
            .try_add_generation("/nix/store/a-generation");

        let outcome = transition.try_select_next("gaming", Some(2));

        let programs = transition.program_runner.programs();
        assert_eq!(addition, Ok(()));
        assert_eq!(
            outcome,
            Err(Error::GenerationAbsence {
                ordinal: 2,
                generation_count: 1,
            })
        );
        assert!(programs.is_empty(), "{programs:?}");
    }

    #[test]
    fn a_boot_writes_the_firmware_list_beside_the_menu_where_the_menu_names_its_path() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let mut flavors = BTreeMap::new();
        flavors.insert("gaming".to_owned(), 0xC3);
        let firmware_parts = FirmwareParts {
            entry_template: "bootnext @boot_index@ @title@\n".to_owned(),
            flavors,
            list_path: "/boot/grub/firmware_generations".to_owned(),
        };
        let menu_parts = RecordMenuParts {
            path: "/boot/grub/grub.cfg".to_owned(),
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @title@ @kernel@\n".to_owned(),
            firmware: Some(Firmware::from(firmware_parts)),
            group_template: None,
            selection_template: None,
            environment: None,
        };
        let desktop_record =
            fixture::boot_record_factory("/nix/store/a-generation/flavors/desktop");
        let record_parts = BootRecordParts {
            kernel: desktop_record.kernel().to_owned(),
            initramfs: desktop_record.initramfs().to_owned(),
            parameters: desktop_record.parameters().to_vec(),
            menu: RecordMenu::from(menu_parts),
            files: desktop_record.files().clone(),
            firmware_selection: None,
            card_signature: false,
        };
        records.insert_boot_record(
            "/nix/store/a-generation/flavors/desktop/boot",
            BootRecord::from(record_parts),
        );
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let texts = transition.file_system.texts();
        let menu_expectation = concat!(
            "set timeout=1\n",
            "entry cymenixos 1 desktop /boot/cymenixos/files/a-generation-flavors-desktop-kernel\n",
            "bootnext C301 cymenixos 1 gaming\n",
        );
        let list_expectation = concat!(
            "C301 gaming 1 /boot/cymenixos/files/a-generation-flavors-gaming-kernel ",
            "/boot/cymenixos/files/a-generation-flavors-gaming-initramfs ",
            "init=/nix/store/a-generation/flavors/gaming/activation\n",
        );
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            texts.get("/boot/grub/grub.cfg").map(String::as_str),
            Some(menu_expectation)
        );
        assert_eq!(
            texts
                .get("/boot/grub/firmware_generations")
                .map(String::as_str),
            Some(list_expectation)
        );
    }

    #[test]
    fn a_boot_writes_no_firmware_list_where_the_menu_names_no_path() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);
        let earlier_texts = transition.file_system.texts();

        let outcome = transition.try_boot("/nix/store/a-generation");

        let texts = transition.file_system.texts();
        let paths: Vec<&String> = texts
            .keys()
            .filter(|path| !earlier_texts.contains_key(*path))
            .collect();
        assert_eq!(outcome, Ok(()));
        assert_eq!(paths, vec!["/boot/grub/grub.cfg"]);
    }

    #[test]
    fn a_boot_completes_the_program_boot_of_the_default_flavor_of_the_newest_generation() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let first = transition.try_boot("/nix/store/a-generation");

        let second = transition.try_boot("/nix/store/b-generation");

        let programs = transition.program_runner.programs();
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(
            programs,
            vec![
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/a-generation/flavors/desktop/signature",
                "/nix/store/b-generation/flavors/desktop/boot",
                "/nix/store/b-generation/flavors/desktop/signature",
            ]
        );
    }

    #[test]
    fn a_boot_offers_the_default_flavor_first_in_the_menu_of_the_default_flavor_of_the_newest_generation()
     {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let flavor_record_parts =
            fixture::flavor_record_parts_factory("gaming", &["desktop", "gaming"]);
        records.insert_flavor_record("/nix/store/b-generation/flavors", flavor_record_parts);
        let gaming_menu_parts = RecordMenuParts {
            path: "/boot/grub/gaming.cfg".to_owned(),
            header: "set timeout=5\n".to_owned(),
            entry_template: "gaming @title@ @parameters@\n".to_owned(),
            firmware: None,
            group_template: None,
            selection_template: None,
            environment: None,
        };
        let gaming_files_parts = FilesParts {
            directory: "/boot/cymenixos".to_owned(),
            mount_point: "/".to_owned(),
            retention: None,
            growths: Vec::new(),
        };
        let gaming_record_parts = BootRecordParts {
            kernel: "/nix/store/b-generation/flavors/gaming/kernel".to_owned(),
            initramfs: "/nix/store/b-generation/flavors/gaming/initramfs".to_owned(),
            parameters: vec!["mitigations=off".to_owned()],
            menu: RecordMenu::from(gaming_menu_parts),
            files: Files::from(gaming_files_parts),
            firmware_selection: None,
            card_signature: false,
        };
        let gaming_record = BootRecord::from(gaming_record_parts);
        records.insert_boot_record("/nix/store/b-generation/flavors/gaming/boot", gaming_record);
        let transition = fixture::transition_factory(records);
        let first = transition.try_boot("/nix/store/a-generation");

        let second = transition.try_boot("/nix/store/b-generation");

        let texts = transition.file_system.texts();
        let expectation = concat!(
            "set timeout=5\n",
            "gaming cymenixos 2 gaming mitigations=off init=/nix/store/b-generation/flavors/gaming/activation\n",
            "gaming cymenixos 2 desktop init=/nix/store/b-generation/flavors/desktop/activation\n",
            "gaming cymenixos 1 of 2 desktop init=/nix/store/a-generation/flavors/desktop/activation\n",
            "gaming cymenixos 1 of 2 gaming init=/nix/store/a-generation/flavors/gaming/activation\n",
        );
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(
            texts.get("/boot/grub/gaming.cfg").map(String::as_str),
            Some(expectation)
        );
    }

    #[test]
    fn a_boot_refuses_a_generation_whose_default_flavor_is_none_of_its_flavors() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let flavor_record_parts =
            fixture::flavor_record_parts_factory("server", &["desktop", "gaming"]);
        records.insert_flavor_record("/nix/store/a-generation/flavors", flavor_record_parts);
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let expectation = Err(Error::Record {
            path: "/nix/store/a-generation/flavors".to_owned(),
            description: "default flavor server not among desktop, gaming".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_switch_refuses_a_change_that_costs_a_reboot() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation/flavors/desktop");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let expectation = Err(Error::CostExcess {
            cost: "a reboot".to_owned(),
        });
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, expectation);
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/a-generation/flavors/desktop")
        );
    }

    #[test]
    fn a_switch_retains_the_flavor_that_runs_now_and_completes_its_program() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation/flavors/gaming");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let generations = transition.profile_store.generations();
        let programs = transition.program_runner.programs();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(generations, vec!["/nix/store/b-generation"]);
        assert_eq!(
            programs,
            vec![
                "/nix/store/b-generation/flavors/desktop/boot",
                "/nix/store/b-generation/flavors/desktop/signature",
                "/nix/store/b-generation/flavors/gaming/switch",
            ]
        );
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/b-generation/flavors/gaming")
        );
    }

    #[test]
    fn a_switch_to_a_generation_without_the_flavor_that_runs_now_takes_its_default_flavor() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let flavor_record_parts = fixture::flavor_record_parts_factory("desktop", &["desktop"]);
        records.insert_flavor_record("/nix/store/b-generation/flavors", flavor_record_parts);
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation/flavors/gaming");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let programs = transition.program_runner.programs();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(
            programs,
            vec![
                "/nix/store/b-generation/flavors/desktop/boot",
                "/nix/store/b-generation/flavors/desktop/signature",
                "/nix/store/b-generation/flavors/desktop/switch",
            ]
        );
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/b-generation/flavors/desktop")
        );
    }

    #[test]
    fn a_switch_whose_activation_fails_leaves_the_profile_and_the_menu_alone() {
        let mut records = RecordReaderFixture::default();
        let flavor_record_parts = fixture::flavor_record_parts_factory("desktop", &["desktop"]);
        records.insert_flavor_record("/nix/store/b-generation/flavors", flavor_record_parts);
        let boot_record = fixture::boot_record_factory("/nix/store/b-generation/flavors/desktop");
        records.insert_boot_record("/nix/store/b-generation/flavors/desktop/boot", boot_record);
        let manifest = fixture::manifest_factory("b");
        records.insert_manifest("/nix/store/b-generation/flavors/desktop/manifest", manifest);
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_switch("/nix/store/b-generation");

        let generations = transition.profile_store.generations();
        let current = transition.state_store.maybe_current_generation();
        let no_generations: Vec<String> = Vec::new();
        assert!(outcome.is_err());
        assert_eq!(generations, no_generations);
        assert_eq!(current, None);
    }

    #[test]
    fn a_switch_without_a_current_generation_takes_the_default_flavor() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_switch("/nix/store/a-generation");

        let programs = transition.program_runner.programs();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(outcome, Ok(Cost::Activation));
        assert_eq!(
            programs,
            vec![
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/a-generation/flavors/desktop/signature",
                "/nix/store/a-generation/flavors/desktop/switch",
            ]
        );
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/a-generation/flavors/desktop")
        );
    }

    #[test]
    fn a_rollback_switches_to_the_generation_before_the_current_one_with_the_same_flavor() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let transition = fixture::transition_factory(records);
        let first_boot = transition.try_boot("/nix/store/a-generation");
        let second_boot = transition.try_boot("/nix/store/b-generation");
        let activation = transition.try_activate("/nix/store/b-generation/flavors/gaming");

        let outcome = transition.try_roll_back();

        let programs = transition.program_runner.programs();
        let current = transition.state_store.maybe_current_generation();
        let texts = transition.file_system.texts();
        let menu_expectation = concat!(
            "set timeout=1\n",
            "entry cymenixos 2 desktop /boot/cymenixos/files/a-generation-flavors-desktop-kernel init=/nix/store/a-generation/flavors/desktop/activation\n",
            "entry cymenixos 2 gaming /boot/cymenixos/files/a-generation-flavors-gaming-kernel init=/nix/store/a-generation/flavors/gaming/activation\n",
            "entry cymenixos 1 of 2 desktop /boot/cymenixos/files/b-generation-flavors-desktop-kernel init=/nix/store/b-generation/flavors/desktop/activation\n",
            "entry cymenixos 1 of 2 gaming /boot/cymenixos/files/b-generation-flavors-gaming-kernel init=/nix/store/b-generation/flavors/gaming/activation\n",
        );
        assert_eq!(first_boot, Ok(()));
        assert_eq!(second_boot, Ok(()));
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(
            programs,
            vec![
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/a-generation/flavors/desktop/signature",
                "/nix/store/b-generation/flavors/desktop/boot",
                "/nix/store/b-generation/flavors/desktop/signature",
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/a-generation/flavors/desktop/signature",
                "/nix/store/a-generation/flavors/gaming/switch",
            ]
        );
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/a-generation/flavors/gaming")
        );
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/b-generation", "/nix/store/a-generation"]
        );
        assert_eq!(
            texts.get("/boot/grub/grub.cfg").map(String::as_str),
            Some(menu_expectation)
        );
    }

    #[test]
    fn a_rollback_after_a_rollback_returns_to_the_generation_rolled_back_from() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let transition = fixture::transition_factory(records);
        let first_switch = transition.try_switch("/nix/store/a-generation");
        let second_switch = transition.try_switch("/nix/store/b-generation");
        let first_rollback = transition.try_roll_back();

        let second_rollback = transition.try_roll_back();

        let current = transition.state_store.maybe_current_generation();
        assert_eq!(first_switch, Ok(Cost::Activation));
        assert_eq!(second_switch, Ok(Cost::Sameness));
        assert_eq!(first_rollback, Ok(Cost::Sameness));
        assert_eq!(second_rollback, Ok(Cost::Sameness));
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/b-generation/flavors/desktop")
        );
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/a-generation", "/nix/store/b-generation"]
        );
    }

    #[test]
    fn a_rollback_from_a_generation_whose_boot_failed_after_its_activation_returns_to_the_newest_in_the_profile()
     {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let transition = fixture::transition_factory(records);
        let first_switch = transition.try_switch("/nix/store/a-generation");
        transition
            .program_runner
            .insert_error_program_name("signature");
        let second_switch = transition.try_switch("/nix/store/b-generation");
        let failed_current = transition.state_store.maybe_current_generation();
        transition.program_runner.clear_error_program_names();

        let outcome = transition.try_roll_back();

        let current = transition.state_store.maybe_current_generation();
        assert_eq!(first_switch, Ok(Cost::Activation));
        assert!(
            matches!(second_switch, Err(Error::Program { .. })),
            "{second_switch:?}"
        );
        assert_eq!(
            failed_current.as_deref(),
            Some("/nix/store/b-generation/flavors/desktop")
        );
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/a-generation/flavors/desktop")
        );
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/a-generation"]
        );
    }

    #[test]
    fn a_rollback_from_a_generation_that_is_no_flavor_generation_is_an_error() {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation");

        let outcome = transition.try_roll_back();

        let expectation = Err(Error::FlavorGenerationForm {
            path: "/nix/store/a-generation".to_owned(),
        });
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_rollback_without_a_current_generation_is_an_error() {
        let records = RecordReaderFixture::default();
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_roll_back();

        assert_eq!(outcome, Err(Error::PreviousGenerationAbsence));
    }

    const FLAVOR_FILES: [&str; 4] = [
        "flavors/desktop/kernel",
        "flavors/desktop/initramfs",
        "flavors/gaming/kernel",
        "flavors/gaming/initramfs",
    ];

    fn spaced_transition_factory(
        machine_generations: &[&str],
        retention: Option<usize>,
        growths: &[&str],
    ) -> Transition<CompositionFixture> {
        let mut records = RecordReaderFixture::default();
        for machine_generation in machine_generations {
            let digest = machine_generation.trim_start_matches("/nix/store/");
            records.insert_machine_generation(machine_generation, digest);
            let generation = format!("{machine_generation}/flavors/desktop");
            let record = fixture::boot_files_record_factory(&generation, retention, growths);
            records.insert_boot_record(&format!("{generation}/boot"), record);
        }
        let transition = fixture::transition_factory(records);
        for machine_generation in machine_generations {
            for flavor_file in FLAVOR_FILES {
                let source = format!("{machine_generation}/{flavor_file}");
                transition.file_system.insert_size(&source, 10);
            }
        }
        transition
    }

    #[test]
    fn a_boot_that_lacks_space_grows_the_boot_volume_before_it_writes() {
        let transition = spaced_transition_factory(&["/nix/store/a-generation"], None, &["growth"]);
        transition
            .file_system
            .insert_available_byte_counts(&[30, 100]);
        transition.volume_growth.grant_enlargements(1);

        let outcome = transition.try_boot("/nix/store/a-generation");

        assert_eq!(outcome, Ok(()));
        assert_eq!(transition.volume_growth.runs(), vec!["growth /"]);
        assert_eq!(transition.file_system.copies().len(), 4);
    }

    fn generation_names(generation: &str) -> [String; 4] {
        [
            format!("{generation}-flavors-desktop-kernel"),
            format!("{generation}-flavors-desktop-initramfs"),
            format!("{generation}-flavors-gaming-kernel"),
            format!("{generation}-flavors-gaming-initramfs"),
        ]
    }

    fn insert_copied_generations(
        transition: &Transition<CompositionFixture>,
        generations: &[&str],
    ) {
        let names: Vec<String> = generations
            .iter()
            .flat_map(|generation| generation_names(generation))
            .collect();
        let name_texts: Vec<&str> = names.iter().map(String::as_str).collect();
        transition
            .file_system
            .insert_entry_names("/boot/cymenixos/files", &name_texts);
        for name in &names {
            let path = format!("/boot/cymenixos/files/{name}");
            transition.file_system.insert_size(&path, 10);
        }
    }

    #[test]
    fn a_boot_that_cannot_grow_releases_the_oldest_generation_the_retention_leaves() {
        let generations = [
            "/nix/store/a-generation",
            "/nix/store/b-generation",
            "/nix/store/c-generation",
        ];
        let transition = spaced_transition_factory(&generations, Some(1), &[]);
        let first = transition.try_boot("/nix/store/a-generation");
        let second = transition.try_boot("/nix/store/b-generation");
        insert_copied_generations(&transition, &["a-generation", "b-generation"]);
        transition
            .file_system
            .insert_available_byte_counts(&[15, 15, 50]);

        let third = transition.try_boot("/nix/store/c-generation");

        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(third, Ok(()));
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/b-generation", "/nix/store/c-generation"]
        );
        let operations = transition.file_system.operations();
        assert!(operations.contains(
            &"remove /boot/cymenixos/files/a-generation-flavors-desktop-kernel".to_owned()
        ));
        assert!(!operations.contains(
            &"remove /boot/cymenixos/files/b-generation-flavors-desktop-kernel".to_owned()
        ));
    }

    #[test]
    fn a_boot_never_releases_the_generation_before_it_which_starts_the_machine_where_it_fails() {
        let generations = ["/nix/store/a-generation", "/nix/store/b-generation"];
        let transition = spaced_transition_factory(&generations, Some(1), &[]);
        let first = transition.try_boot("/nix/store/a-generation");
        insert_copied_generations(&transition, &["a-generation"]);
        transition
            .file_system
            .insert_available_byte_counts(&[15, 15, 15]);

        let second = transition.try_boot("/nix/store/b-generation");

        assert_eq!(first, Ok(()));
        assert!(matches!(second, Err(Error::BootSpaceShortage { .. })));
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/a-generation"]
        );
        assert!(!transition.file_system.operations().contains(
            &"remove /boot/cymenixos/files/a-generation-flavors-desktop-kernel".to_owned()
        ));
    }

    #[test]
    fn a_boot_that_nothing_frees_space_for_is_refused_before_it_writes() {
        let transition = spaced_transition_factory(&["/nix/store/a-generation"], Some(1), &[]);
        transition.file_system.insert_available_byte_counts(&[5]);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let refusal = Error::BootSpaceShortage {
            needed_bytes: 40,
            available_bytes: 5,
        };
        assert_eq!(outcome, Err(refusal));
        assert_eq!(transition.file_system.copies(), Vec::<String>::new());
        assert_eq!(
            transition.file_system.texts().get("/boot/grub/grub.cfg"),
            None
        );
    }

    #[test]
    fn a_kernel_two_generations_share_is_on_the_boot_volume_once() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let shared_record = fixture::boot_record_factory("/nix/store/a-generation/flavors/desktop");
        records.insert_boot_record(
            "/nix/store/b-generation/flavors/desktop/boot",
            shared_record,
        );
        let transition = fixture::transition_factory(records);
        let first = transition.try_boot("/nix/store/a-generation");

        let second = transition.try_boot("/nix/store/b-generation");

        let texts = transition.file_system.texts();
        let menu = texts
            .get("/boot/grub/grub.cfg")
            .cloned()
            .unwrap_or_default();
        let shared_count = menu
            .matches("/boot/cymenixos/files/a-generation-flavors-desktop-kernel")
            .count();
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(shared_count, 2);
    }

    #[test]
    fn a_refused_boot_removes_no_file_and_adds_no_generation() {
        let generations = ["/nix/store/a-generation", "/nix/store/b-generation"];
        let transition = spaced_transition_factory(&generations, Some(1), &[]);
        let first = transition.try_boot("/nix/store/a-generation");
        let a_names = [
            "a-generation-flavors-desktop-kernel",
            "a-generation-flavors-desktop-initramfs",
            "a-generation-flavors-gaming-kernel",
            "a-generation-flavors-gaming-initramfs",
        ];
        transition
            .file_system
            .insert_entry_names("/boot/cymenixos/files", &a_names);
        for a_name in a_names {
            let path = format!("/boot/cymenixos/files/{a_name}");
            transition.file_system.insert_size(&path, 5);
        }
        for flavor_file in FLAVOR_FILES {
            let source = format!("/nix/store/b-generation/{flavor_file}");
            transition.file_system.insert_size(&source, 100);
        }
        transition.file_system.insert_available_byte_counts(&[15]);
        let operation_count = transition.file_system.operations().len();

        let second = transition.try_boot("/nix/store/b-generation");

        let refusal = Error::BootSpaceShortage {
            needed_bytes: 400,
            available_bytes: 15,
        };
        assert_eq!(first, Ok(()));
        assert_eq!(second, Err(refusal));
        assert_eq!(transition.file_system.operations().len(), operation_count);
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/a-generation"]
        );
    }

    #[test]
    fn a_boot_whose_signature_fails_restores_the_menu_and_retains_every_boot_file_it_found() {
        let generations = ["/nix/store/a-generation", "/nix/store/b-generation"];
        let transition = spaced_transition_factory(&generations, None, &[]);
        let first = transition.try_boot("/nix/store/a-generation");
        let menu_path = "/boot/grub/grub.cfg";
        let archive_path = "/boot/cymenixos/early_files/archive";
        let first_menu = transition.file_system.texts().get(menu_path).cloned();
        transition
            .file_system
            .insert_entry_names("/boot/cymenixos/files", &["stale-kernel"]);
        transition
            .file_system
            .insert_text(archive_path, "archive of a");
        transition
            .program_runner
            .insert_error_program_name("signature");

        let second = transition.try_boot("/nix/store/b-generation");

        let texts = transition.file_system.texts();
        let operations = transition.file_system.operations();
        assert_eq!(first, Ok(()));
        assert!(matches!(second, Err(Error::Program { .. })), "{second:?}");
        assert_eq!(texts.get(menu_path).cloned(), first_menu);
        assert_eq!(
            texts.get(archive_path).map(String::as_str),
            Some("archive of a")
        );
        assert!(
            !operations.contains(&"remove /boot/cymenixos/files/stale-kernel".to_owned()),
            "{operations:?}"
        );
        assert_eq!(
            transition.profile_store.generations(),
            vec!["/nix/store/a-generation"]
        );
    }

    #[test]
    fn a_boot_removes_the_stale_boot_files_only_once_the_signature_succeeded() {
        let generations = ["/nix/store/a-generation"];
        let transition = spaced_transition_factory(&generations, None, &[]);
        transition
            .file_system
            .insert_entry_names("/boot/cymenixos/files", &["stale-kernel"]);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let operations = transition.file_system.operations();
        let programs = transition.program_runner.programs();
        let removal_position = operations
            .iter()
            .position(|operation| operation == "remove /boot/cymenixos/files/stale-kernel");
        let snapshot_removal_position = operations
            .iter()
            .position(|operation| operation == "remove /run/cymenixos/boot_snapshot");
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            programs.last().map(String::as_str),
            Some("/nix/store/a-generation/flavors/desktop/signature")
        );
        assert!(removal_position.is_some(), "{operations:?}");
        assert!(
            snapshot_removal_position < removal_position,
            "{operations:?}"
        );
    }

    #[test]
    fn a_boot_retains_every_companion_of_a_stated_boot_file_and_removes_those_of_a_stale_one() {
        let generations = ["/nix/store/a-generation"];
        let transition = spaced_transition_factory(&generations, None, &[]);
        let kernel_name = "a-generation-flavors-desktop-kernel";
        let companion_name = "a-generation-flavors-desktop-kernel.sig";
        transition.file_system.insert_entry_names(
            "/boot/cymenixos/files",
            &[
                kernel_name,
                companion_name,
                "stale-kernel",
                "stale-kernel.sig",
            ],
        );

        let outcome = transition.try_boot("/nix/store/a-generation");

        let operations = transition.file_system.operations();
        let removal = |name: &str| format!("remove /boot/cymenixos/files/{name}");
        assert_eq!(outcome, Ok(()));
        assert!(
            !operations.contains(&removal(companion_name)),
            "{operations:?}"
        );
        assert!(
            operations.contains(&removal("stale-kernel")),
            "{operations:?}"
        );
        assert!(
            operations.contains(&removal("stale-kernel.sig")),
            "{operations:?}"
        );
    }
}
