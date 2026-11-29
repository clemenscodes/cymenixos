use std::collections::BTreeMap;

use transition_core_account::account::Account;
use transition_core_account::allocation::Allocation;
use transition_core_account::allocation::AllocationParts;
use transition_core_account::identifier_source::IdentifierSource;
use transition_core_account::password_source::PasswordSource;
use transition_core_generation::cost::Cost;
use transition_core_link::operation::Operation;
use transition_core_link::synchronization::Synchronization;
use transition_core_link::synchronization::SynchronizationParts;
use transition_core_menu::boot_entry::BootEntry;
use transition_core_menu::boot_entry::BootEntryParts;
use transition_core_menu::menu::Menu;
use transition_core_menu::menu::MenuParts;

use crate::Error;
use crate::composition::Composition;
use crate::current_generation::CurrentGeneration;
use crate::port::account_database::AccountDatabase;
use crate::port::file_system::FileSystem;
use crate::port::plan_runner::PlanRunner;
use crate::port::profile_store::ProfileStore;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use crate::realized_account::RealizedAccount;
use crate::realized_account::RealizedAccountParts;

pub struct Transition<C: Composition> {
    file_system: C::FileSystem,
    record_reader: C::RecordReader,
    state_store: C::StateStore,
    account_database: C::AccountDatabase,
    profile_store: C::ProfileStore,
    plan_runner: C::PlanRunner,
}

pub struct TransitionParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub record_reader: C::RecordReader,
    pub state_store: C::StateStore,
    pub account_database: C::AccountDatabase,
    pub profile_store: C::ProfileStore,
    pub plan_runner: C::PlanRunner,
}

impl<C: Composition> From<TransitionParts<C>> for Transition<C> {
    fn from(parts: TransitionParts<C>) -> Self {
        let TransitionParts {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            plan_runner,
        } = parts;
        Self {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            plan_runner,
        }
    }
}

fn record_path(generation: &str, record_name: &str) -> String {
    format!("{generation}/{record_name}")
}

fn record_error(path: &str, description: &impl core::fmt::Display) -> Error {
    Error::Record {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

fn file_system_error(path: &str, description: &impl core::fmt::Display) -> Error {
    Error::FileSystem {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

fn state_error(description: &impl core::fmt::Display) -> Error {
    Error::State {
        description: description.to_string(),
    }
}

fn base_name(path: &str) -> &str {
    path.rsplit('/').next().unwrap_or(path)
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
    pub fn try_activate(&self, generation: &str) -> Result<(), Error> {
        self.try_synchronize_configuration(generation)?;
        self.try_realize_accounts(generation)?;
        self.state_store
            .try_mark_current_generation(generation)
            .map_err(|error| state_error(&error))
    }

    pub fn try_boot(&self, generation: &str) -> Result<(), Error> {
        self.profile_store
            .try_add_generation(generation)
            .map_err(|error| Error::Profile {
                description: error.to_string(),
            })?;
        let generations =
            self.profile_store
                .try_list_generations()
                .map_err(|error| Error::Profile {
                    description: error.to_string(),
                })?;
        let newest_record_path = record_path(generation, "boot.json");
        let newest_record = self
            .record_reader
            .try_read_boot_record(&newest_record_path)
            .map_err(|error| record_error(&newest_record_path, &error))?;
        let mut entries = Vec::new();
        let generation_count = generations.len();
        for (position, generation_path) in generations.iter().enumerate().rev() {
            let entry = self.try_install_boot_files(generation_path, position, generation_count)?;
            entries.push(entry);
        }
        let menu_parts = MenuParts {
            header: newest_record.menu_header().to_owned(),
            entry_template: newest_record.entry_template().to_owned(),
            entries,
        };
        let menu = Menu::from(menu_parts);
        let menu_text = menu.to_string();
        let menu_path = newest_record.menu_path();
        self.file_system
            .try_write_text(menu_path, &menu_text)
            .map_err(|error| file_system_error(menu_path, &error))
    }

    pub fn try_switch(&self, generation: &str) -> Result<Cost, Error> {
        let next_manifest_path = record_path(generation, "manifest.json");
        let next_manifest = self
            .record_reader
            .try_read_manifest(&next_manifest_path)
            .map_err(|error| record_error(&next_manifest_path, &error))?;
        let current = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        let cost = match current {
            CurrentGeneration::Absence => Cost::Activation,
            CurrentGeneration::Presence { path } => {
                let current_manifest_path = record_path(&path, "manifest.json");
                let current_manifest = self
                    .record_reader
                    .try_read_manifest(&current_manifest_path)
                    .map_err(|error| record_error(&current_manifest_path, &error))?;
                current_manifest.change_cost(&next_manifest)
            }
        };
        if cost > Cost::Activation {
            return Err(Error::CostExcess {
                cost: cost.to_string(),
            });
        }
        self.try_boot(generation)?;
        self.try_activate(generation)?;
        let plan_path = record_path(generation, "switch");
        self.plan_runner
            .try_follow_plan(&plan_path)
            .map_err(|error| Error::Plan {
                path: plan_path.clone(),
                description: error.to_string(),
            })?;
        Ok(cost)
    }

    pub fn try_roll_back(&self) -> Result<Cost, Error> {
        let generations =
            self.profile_store
                .try_list_generations()
                .map_err(|error| Error::Profile {
                    description: error.to_string(),
                })?;
        let current = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        let CurrentGeneration::Presence { path } = current else {
            return Err(Error::PreviousGenerationAbsence);
        };
        let maybe_current_position = generations
            .iter()
            .rposition(|generation| *generation == path);
        let maybe_previous = maybe_current_position
            .and_then(|position| position.checked_sub(1))
            .and_then(|position| generations.get(position));
        let Some(previous) = maybe_previous else {
            return Err(Error::PreviousGenerationAbsence);
        };
        let previous_generation = previous.clone();
        self.try_switch(&previous_generation)
    }

    fn try_install_boot_files(
        &self,
        generation: &str,
        position: usize,
        generation_count: usize,
    ) -> Result<BootEntry, Error> {
        let path = record_path(generation, "boot.json");
        let record = self
            .record_reader
            .try_read_boot_record(&path)
            .map_err(|error| record_error(&path, &error))?;
        let directory = format!("{}/{}", record.boot_directory(), base_name(generation));
        let kernel_path = format!("{directory}/kernel");
        let initramfs_path = format!("{directory}/initramfs");
        self.file_system
            .try_copy_file(record.kernel(), &kernel_path)
            .map_err(|error| file_system_error(&kernel_path, &error))?;
        self.file_system
            .try_copy_file(record.initramfs(), &initramfs_path)
            .map_err(|error| file_system_error(&initramfs_path, &error))?;
        let mount_point = record.boot_mount_point();
        let number = position + 1;
        let title = if number == generation_count {
            format!("cymenixos {number}")
        } else {
            format!("cymenixos {number} of {generation_count}")
        };
        let mut parameters = record.parameters().to_vec();
        let init_parameter = format!("init={generation}/activation");
        parameters.push(init_parameter);
        let parts = BootEntryParts {
            title,
            kernel: menu_relative_path(&kernel_path, mount_point),
            initramfs: menu_relative_path(&initramfs_path, mount_point),
            parameters,
        };
        Ok(BootEntry::from(parts))
    }

    fn try_synchronize_configuration(&self, generation: &str) -> Result<(), Error> {
        let path = record_path(generation, "configuration.json");
        let desired_links = self
            .record_reader
            .try_read_links(&path)
            .map_err(|error| record_error(&path, &error))?;
        let previous_links = self
            .state_store
            .try_read_managed_links()
            .map_err(|error| state_error(&error))?;
        let mut presences = BTreeMap::new();
        for link in desired_links.iter().chain(previous_links.iter()) {
            let link_path = link.path();
            let presence = self
                .file_system
                .try_read_presence(link_path)
                .map_err(|error| file_system_error(link_path, &error))?;
            presences.insert(link_path.to_owned(), presence);
        }
        let stored_links = desired_links.clone();
        let parts = SynchronizationParts {
            desired_links,
            previous_links,
            presences,
        };
        let synchronization = Synchronization::try_from(parts).map_err(|errors| Error::Drift {
            descriptions: errors.iter().map(ToString::to_string).collect(),
        })?;
        for operation in synchronization.operations() {
            self.try_apply_operation(operation)?;
        }
        self.state_store
            .try_write_managed_links(&stored_links)
            .map_err(|error| state_error(&error))
    }

    fn try_apply_operation(&self, operation: &Operation) -> Result<(), Error> {
        match operation {
            Operation::Creation { link } | Operation::Replacement { link } => self
                .file_system
                .try_place_link(link)
                .map_err(|error| file_system_error(link.path(), &error)),
            Operation::Removal { path } => self
                .file_system
                .try_remove_entry(path)
                .map_err(|error| file_system_error(path, &error)),
        }
    }

    fn try_realize_accounts(&self, generation: &str) -> Result<(), Error> {
        let path = record_path(generation, "accounts.json");
        let accounts = self
            .record_reader
            .try_read_accounts(&path)
            .map_err(|error| record_error(&path, &error))?;
        let previous_allocation = self
            .state_store
            .try_read_allocation()
            .map_err(|error| state_error(&error))?;
        let account_names = accounts
            .iter()
            .map(|account| account.name().to_owned())
            .collect();
        let mut fixed_identifiers = BTreeMap::new();
        for account in &accounts {
            if let IdentifierSource::Fixed { number } = account.identifier_source() {
                let account_name = account.name().to_owned();
                fixed_identifiers.insert(account_name, number);
            }
        }
        let allocation_parts = AllocationParts {
            previous_allocation,
            account_names,
            fixed_identifiers,
        };
        let allocation = Allocation::from(allocation_parts);
        let mut realized_accounts = Vec::new();
        for account in &accounts {
            let realized_account = self.try_realize_account(account, &allocation)?;
            realized_accounts.push(realized_account);
        }
        self.account_database
            .try_write_accounts(&realized_accounts)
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
    ) -> Result<RealizedAccount, Error> {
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
        let parts = RealizedAccountParts {
            name: name.to_owned(),
            identifier,
            home: account.home().to_owned(),
            shell: account.shell().to_owned(),
            password_hash,
        };
        Ok(RealizedAccount::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use core::fmt;
    use std::sync::Mutex;
    use transition_core_account::account::AccountParts;
    use transition_core_generation::manifest::Manifest;
    use transition_core_generation::manifest_entry::ManifestEntry;
    use transition_core_generation::manifest_entry::ManifestEntryParts;
    use transition_core_link::link::Link;
    use transition_core_link::link::LinkParts;
    use transition_core_link::presence::Presence;

    use crate::boot_record::BootRecord;
    use crate::boot_record::BootRecordParts;

    mod fixture {
        use super::*;

        #[derive(Debug)]
        pub struct FixtureError {
            pub description: String,
        }

        impl fmt::Display for FixtureError {
            fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
                formatter.write_str(&self.description)
            }
        }

        impl core::error::Error for FixtureError {}

        pub fn absence_error(path: &str) -> FixtureError {
            FixtureError {
                description: format!("{path} is absent"),
            }
        }

        #[derive(Default)]
        pub struct FileSystemFixture {
            pub links: Mutex<BTreeMap<String, String>>,
            pub texts: Mutex<BTreeMap<String, String>>,
            pub copies: Mutex<Vec<String>>,
        }

        impl FileSystem for FileSystemFixture {
            type Error = FixtureError;

            fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error> {
                let links = self.links.lock().map_err(|_| absence_error(path))?;
                let texts = self.texts.lock().map_err(|_| absence_error(path))?;
                let presence = match (links.get(path), texts.contains_key(path)) {
                    (Some(target), _) => Presence::Link {
                        target: target.clone(),
                    },
                    (None, true) => Presence::Entry,
                    (None, false) => Presence::Absence,
                };
                Ok(presence)
            }

            fn try_place_link(&self, link: &Link) -> Result<(), Self::Error> {
                let mut links = self.links.lock().map_err(|_| absence_error(link.path()))?;
                links.insert(link.path().to_owned(), link.target().to_owned());
                Ok(())
            }

            fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error> {
                let mut links = self.links.lock().map_err(|_| absence_error(path))?;
                links.remove(path);
                Ok(())
            }

            fn try_read_text(&self, path: &str) -> Result<String, Self::Error> {
                let texts = self.texts.lock().map_err(|_| absence_error(path))?;
                texts.get(path).cloned().ok_or_else(|| absence_error(path))
            }

            fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error> {
                let mut copies = self.copies.lock().map_err(|_| absence_error(target))?;
                copies.push(format!("{source} {target}"));
                Ok(())
            }

            fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error> {
                let mut texts = self.texts.lock().map_err(|_| absence_error(path))?;
                texts.insert(path.to_owned(), text.to_owned());
                Ok(())
            }
        }

        #[derive(Default)]
        pub struct RecordReaderFixture {
            pub links: BTreeMap<String, Vec<Link>>,
            pub accounts: BTreeMap<String, Vec<Account>>,
            pub boot_records: BTreeMap<String, BootRecord>,
            pub manifests: BTreeMap<String, Manifest>,
        }

        impl RecordReader for RecordReaderFixture {
            type Error = FixtureError;

            fn try_read_links(&self, path: &str) -> Result<Vec<Link>, Self::Error> {
                self.links
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }

            fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error> {
                self.accounts
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }

            fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error> {
                self.boot_records
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }

            fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error> {
                self.manifests
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }
        }

        #[derive(Default)]
        pub struct StateStoreFixture {
            pub managed_links: Mutex<Vec<Link>>,
            pub allocation: Mutex<Allocation>,
            pub current_generation: Mutex<Option<String>>,
        }

        impl StateStore for StateStoreFixture {
            type Error = FixtureError;

            fn try_read_managed_links(&self) -> Result<Vec<Link>, Self::Error> {
                self.managed_links
                    .lock()
                    .map(|links| links.clone())
                    .map_err(|_| absence_error("links"))
            }

            fn try_write_managed_links(&self, links: &[Link]) -> Result<(), Self::Error> {
                let mut managed_links = self
                    .managed_links
                    .lock()
                    .map_err(|_| absence_error("links"))?;
                *managed_links = links.to_vec();
                Ok(())
            }

            fn try_read_allocation(&self) -> Result<Allocation, Self::Error> {
                self.allocation
                    .lock()
                    .map(|allocation| allocation.clone())
                    .map_err(|_| absence_error("allocation"))
            }

            fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error> {
                let mut stored_allocation = self
                    .allocation
                    .lock()
                    .map_err(|_| absence_error("allocation"))?;
                *stored_allocation = allocation.clone();
                Ok(())
            }

            fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error> {
                let current = self
                    .current_generation
                    .lock()
                    .map_err(|_| absence_error("current"))?;
                let generation = match current.as_ref() {
                    Some(path) => CurrentGeneration::Presence { path: path.clone() },
                    None => CurrentGeneration::Absence,
                };
                Ok(generation)
            }

            fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error> {
                let mut current = self
                    .current_generation
                    .lock()
                    .map_err(|_| absence_error("current"))?;
                *current = Some(path.to_owned());
                Ok(())
            }
        }

        #[derive(Default)]
        pub struct AccountDatabaseFixture {
            pub accounts: Mutex<Vec<RealizedAccount>>,
        }

        impl AccountDatabase for AccountDatabaseFixture {
            type Error = FixtureError;

            fn try_write_accounts(&self, accounts: &[RealizedAccount]) -> Result<(), Self::Error> {
                let mut stored_accounts = self
                    .accounts
                    .lock()
                    .map_err(|_| absence_error("accounts"))?;
                *stored_accounts = accounts.to_vec();
                Ok(())
            }
        }

        #[derive(Default)]
        pub struct ProfileStoreFixture {
            pub generations: Mutex<Vec<String>>,
        }

        impl ProfileStore for ProfileStoreFixture {
            type Error = FixtureError;

            fn try_add_generation(&self, path: &str) -> Result<(), Self::Error> {
                let mut generations = self
                    .generations
                    .lock()
                    .map_err(|_| absence_error("profile"))?;
                if generations.last().map(String::as_str) != Some(path) {
                    generations.push(path.to_owned());
                }
                Ok(())
            }

            fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
                self.generations
                    .lock()
                    .map(|generations| generations.clone())
                    .map_err(|_| absence_error("profile"))
            }
        }

        #[derive(Default)]
        pub struct PlanRunnerFixture {
            pub plans: Mutex<Vec<String>>,
        }

        impl PlanRunner for PlanRunnerFixture {
            type Error = FixtureError;

            fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error> {
                let mut plans = self.plans.lock().map_err(|_| absence_error(path))?;
                plans.push(path.to_owned());
                Ok(())
            }
        }

        pub struct CompositionFixture;

        impl Composition for CompositionFixture {
            type FileSystem = FileSystemFixture;
            type RecordReader = RecordReaderFixture;
            type StateStore = StateStoreFixture;
            type AccountDatabase = AccountDatabaseFixture;
            type ProfileStore = ProfileStoreFixture;
            type PlanRunner = PlanRunnerFixture;
        }

        pub fn link_factory(path: &str, target: &str) -> Link {
            let parts = LinkParts {
                path: path.to_owned(),
                target: target.to_owned(),
            };
            Link::from(parts)
        }

        pub fn manifest_factory(kernel_digest: &str) -> Manifest {
            let parts = ManifestEntryParts {
                port_name: "startup.kernel".to_owned(),
                adapter_name: "linux".to_owned(),
                digest: kernel_digest.to_owned(),
                adapter_cost: Cost::Reboot,
                setting_costs: vec![Cost::Reboot],
            };
            Manifest::from(vec![ManifestEntry::from(parts)])
        }

        pub fn boot_record_factory(generation: &str) -> BootRecord {
            let parts = BootRecordParts {
                kernel: format!("{generation}/kernel"),
                initramfs: format!("{generation}/initramfs"),
                parameters: Vec::new(),
                menu_path: "/boot/grub/grub.cfg".to_owned(),
                menu_header: "set timeout=1\n".to_owned(),
                entry_template: "entry @title@ @kernel@ @parameters@\n".to_owned(),
                boot_directory: "/boot/cymenixos".to_owned(),
                boot_mount_point: "/".to_owned(),
            };
            BootRecord::from(parts)
        }

        pub fn records_factory(generations: &[(&str, &str)]) -> RecordReaderFixture {
            let mut records = RecordReaderFixture::default();
            for (generation, kernel_digest) in generations {
                let generation_text = (*generation).to_owned();
                records.links.insert(
                    format!("{generation_text}/configuration.json"),
                    vec![link_factory(
                        "/etc/hostname",
                        &format!("{generation_text}/hostname"),
                    )],
                );
                let account_parts = AccountParts {
                    name: "clemens".to_owned(),
                    home: "/home/clemens".to_owned(),
                    shell: "/bin/zsh".to_owned(),
                    identifier_source: IdentifierSource::Allocation,
                    password_source: PasswordSource::HashFile {
                        path: "/persist/password".to_owned(),
                    },
                };
                records.accounts.insert(
                    format!("{generation_text}/accounts.json"),
                    vec![Account::from(account_parts)],
                );
                records.boot_records.insert(
                    format!("{generation_text}/boot.json"),
                    boot_record_factory(&generation_text),
                );
                records.manifests.insert(
                    format!("{generation_text}/manifest.json"),
                    manifest_factory(kernel_digest),
                );
            }
            records
        }

        pub fn transition_factory(records: RecordReaderFixture) -> Transition<CompositionFixture> {
            let file_system = FileSystemFixture::default();
            if let Ok(mut texts) = file_system.texts.lock() {
                texts.insert("/persist/password".to_owned(), "$y$hash\n".to_owned());
            }
            let parts = TransitionParts {
                file_system,
                record_reader: records,
                state_store: StateStoreFixture::default(),
                account_database: AccountDatabaseFixture::default(),
                profile_store: ProfileStoreFixture::default(),
                plan_runner: PlanRunnerFixture::default(),
            };
            Transition::from(parts)
        }
    }

    #[test]
    fn an_activation_links_the_configuration_realizes_the_accounts_and_marks_the_generation() {
        let records = fixture::records_factory(&[("/nix/store/a-generation", "a")]);
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let links = transition
            .file_system
            .links
            .lock()
            .map(|links| links.clone())
            .unwrap_or_default();
        let accounts = transition
            .account_database
            .accounts
            .lock()
            .map(|accounts| accounts.clone())
            .unwrap_or_default();
        let current = transition
            .state_store
            .current_generation
            .lock()
            .map(|current| current.clone())
            .unwrap_or_default();
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            links.get("/etc/hostname").map(String::as_str),
            Some("/nix/store/a-generation/hostname")
        );
        assert_eq!(
            accounts.first().map(RealizedAccount::identifier),
            Some(1000)
        );
        assert_eq!(
            accounts
                .first()
                .and_then(RealizedAccount::maybe_password_hash),
            Some("$y$hash")
        );
        assert_eq!(current.as_deref(), Some("/nix/store/a-generation"));
    }

    #[test]
    fn an_activation_refuses_a_managed_path_changed_by_hand() {
        let records = fixture::records_factory(&[("/nix/store/b-generation", "b")]);
        let transition = fixture::transition_factory(records);
        if let Ok(mut managed_links) = transition.state_store.managed_links.lock() {
            managed_links.push(fixture::link_factory(
                "/etc/hostname",
                "/nix/store/a-generation/hostname",
            ));
        }
        if let Ok(mut texts) = transition.file_system.texts.lock() {
            texts.insert("/etc/hostname".to_owned(), "edited".to_owned());
        }

        let outcome = transition.try_activate("/nix/store/b-generation");

        assert!(matches!(outcome, Err(Error::Drift { .. })));
    }

    #[test]
    fn a_boot_writes_the_menu_with_every_generation_newest_first() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "b"),
        ]);
        let transition = fixture::transition_factory(records);

        let first = transition.try_boot("/nix/store/a-generation");
        let second = transition.try_boot("/nix/store/b-generation");

        let texts = transition
            .file_system
            .texts
            .lock()
            .map(|texts| texts.clone())
            .unwrap_or_default();
        let menu = texts
            .get("/boot/grub/grub.cfg")
            .cloned()
            .unwrap_or_default();
        let expectation = "set timeout=1\nentry cymenixos 2 /boot/cymenixos/b-generation/kernel init=/nix/store/b-generation/activation\nentry cymenixos 1 of 2 /boot/cymenixos/a-generation/kernel init=/nix/store/a-generation/activation\n";
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(menu, expectation);
    }

    #[test]
    fn a_switch_refuses_a_change_that_costs_a_reboot() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "b"),
        ]);
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let expectation = Err(Error::CostExcess {
            cost: "a reboot".to_owned(),
        });
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_switch_of_an_equal_kernel_follows_the_plan_of_the_generation() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "a"),
        ]);
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let plans = transition
            .plan_runner
            .plans
            .lock()
            .map(|plans| plans.clone())
            .unwrap_or_default();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(plans, vec!["/nix/store/b-generation/switch"]);
    }

    #[test]
    fn a_rollback_switches_to_the_generation_before_the_current_one() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "a"),
        ]);
        let transition = fixture::transition_factory(records);
        let first_boot = transition.try_boot("/nix/store/a-generation");
        let second_boot = transition.try_boot("/nix/store/b-generation");
        let activation = transition.try_activate("/nix/store/b-generation");

        let outcome = transition.try_roll_back();

        let plans = transition
            .plan_runner
            .plans
            .lock()
            .map(|plans| plans.clone())
            .unwrap_or_default();
        assert_eq!(first_boot, Ok(()));
        assert_eq!(second_boot, Ok(()));
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(plans, vec!["/nix/store/a-generation/switch"]);
    }
}
