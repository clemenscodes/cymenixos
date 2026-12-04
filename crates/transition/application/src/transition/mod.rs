pub mod parts;

use std::collections::BTreeMap;
use std::collections::BTreeSet;

use transition_core_account::account::Account;
use transition_core_account::allocation::Allocation;
use transition_core_account::allocation::parts::AllocationParts;
use transition_core_account::identifier_source::IdentifierSource;
use transition_core_account::password_source::PasswordSource;
use transition_core_generation::cost::Cost;
use transition_core_menu::boot_entry::BootEntry;
use transition_core_menu::boot_entry::parts::BootEntryParts;
use transition_core_menu::menu::Menu;
use transition_core_menu::menu::parts::MenuParts;

use crate::Error;
use crate::account_kind::AccountKind;
use crate::composition::Composition;
use crate::current_generation::CurrentGeneration;
use crate::database_account::DatabaseAccount;
use crate::database_account::parts::DatabaseAccountParts;
use crate::database_group::DatabaseGroup;
use crate::database_group::parts::DatabaseGroupParts;
use crate::error::file_system_error;
use crate::error::profile_error;
use crate::error::record_error;
use crate::error::state_error;
use crate::flavor_generation::FlavorGeneration;
use crate::flavor_generation::parts::FlavorGenerationParts;
use crate::flavor_record::FlavorRecord;
use crate::machine_root::MachineRoot;
use crate::port::account_database::AccountDatabase;
use crate::port::file_system::FileSystem;
use crate::port::profile_store::ProfileStore;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use crate::synchronizer::Synchronizer;
use crate::synchronizer::parts::SynchronizerParts;
use crate::synchronizer::record_path;
use parts::TransitionParts;

pub struct Transition<C: Composition> {
    file_system: C::FileSystem,
    record_reader: C::RecordReader,
    state_store: C::StateStore,
    account_database: C::AccountDatabase,
    profile_store: C::ProfileStore,
    plan_runner: C::PlanRunner,
    root: MachineRoot,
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
            root,
        } = parts;
        Self {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            plan_runner,
            root,
        }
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
        let synchronizer = self.synchronizer();
        let stated_entries = synchronizer.try_read_stated_entries(generation)?;
        synchronizer.try_synchronize_entries(&stated_entries)?;
        self.try_realize_accounts(generation)?;
        synchronizer.try_mark_current_generation(generation)
    }

    pub fn try_boot(&self, machine_generation: &str) -> Result<(), Error> {
        self.profile_store
            .try_add_generation(machine_generation)
            .map_err(|error| profile_error(&error))?;
        let machine_generations = self
            .profile_store
            .try_list_generations()
            .map_err(|error| profile_error(&error))?;
        let newest_flavor_record = self.try_read_flavor_record(machine_generation)?;
        let newest_flavor_generation_parts = FlavorGenerationParts {
            machine_generation: machine_generation.to_owned(),
            flavor: newest_flavor_record.default_flavor().to_owned(),
        };
        let newest_flavor_generation = FlavorGeneration::from(newest_flavor_generation_parts);
        let newest_generation = newest_flavor_generation.to_string();
        let newest_record_path = record_path(&newest_generation, "boot.json");
        let newest_record = self
            .record_reader
            .try_read_boot_record(&newest_record_path)
            .map_err(|error| record_error(&newest_record_path, &error))?;
        let mut entries = Vec::new();
        let generation_count = machine_generations.len();
        for (position, machine_generation_path) in machine_generations.iter().enumerate().rev() {
            let flavor_record = self.try_read_flavor_record(machine_generation_path)?;
            for flavor in flavor_record.menu_flavors() {
                let flavor_generation_parts = FlavorGenerationParts {
                    machine_generation: machine_generation_path.clone(),
                    flavor: flavor.to_owned(),
                };
                let flavor_generation = FlavorGeneration::from(flavor_generation_parts);
                let entry =
                    self.try_install_boot_files(&flavor_generation, position, generation_count)?;
                entries.push(entry);
            }
        }
        self.synchronizer()
            .try_follow_plan(&newest_generation, "boot")?;
        let record_menu = newest_record.menu();
        let menu_parts = MenuParts {
            header: record_menu.header().to_owned(),
            entry_template: record_menu.entry_template().to_owned(),
            entries,
        };
        let menu = Menu::from(menu_parts);
        let menu_text = menu.to_string();
        let record_menu_path = record_menu.path();
        let menu_path = self.root.place_path(record_menu_path);
        self.file_system
            .try_write_text(&menu_path, &menu_text)
            .map_err(|error| file_system_error(&menu_path, &error))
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
        self.try_activate(&generation)?;
        self.try_boot(machine_generation)?;
        synchronizer.try_follow_plan(&generation, "switch")?;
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
            plan_runner: &self.plan_runner,
        };
        Synchronizer::from(parts)
    }

    fn try_read_flavor_record(&self, machine_generation: &str) -> Result<FlavorRecord, Error> {
        let path = record_path(machine_generation, "flavors.json");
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
        flavor_generation: &FlavorGeneration,
        position: usize,
        generation_count: usize,
    ) -> Result<BootEntry, Error> {
        let generation = flavor_generation.to_string();
        let path = record_path(&generation, "boot.json");
        let record = self
            .record_reader
            .try_read_boot_record(&path)
            .map_err(|error| record_error(&path, &error))?;
        let machine_generation_name = base_name(flavor_generation.machine_generation());
        let flavor = flavor_generation.flavor();
        let files = record.files();
        let boot_directory = files.directory();
        let directory = format!("{boot_directory}/{machine_generation_name}/{flavor}");
        let kernel_path = format!("{directory}/kernel");
        let initramfs_path = format!("{directory}/initramfs");
        let placed_kernel_path = self.root.place_path(&kernel_path);
        let placed_initramfs_path = self.root.place_path(&initramfs_path);
        self.file_system
            .try_copy_file(record.kernel(), &placed_kernel_path)
            .map_err(|error| file_system_error(&placed_kernel_path, &error))?;
        self.file_system
            .try_copy_file(record.initramfs(), &placed_initramfs_path)
            .map_err(|error| file_system_error(&placed_initramfs_path, &error))?;
        let mount_point = files.mount_point();
        let ordinal = position + 1;
        let title = if ordinal == generation_count {
            format!("cymenixos {ordinal} {flavor}")
        } else {
            format!("cymenixos {ordinal} of {generation_count} {flavor}")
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
        let groups_path = record_path(generation, "groups.json");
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
            previous_allocation,
            account_names,
            service_account_names,
            group_names: group_names.iter().cloned().collect(),
            fixed_identifiers,
        };
        let allocation = Allocation::from(allocation_parts);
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
            IdentifierSource::Allocation | IdentifierSource::Fixed { .. } => AccountKind::Person,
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
    let personal_names = accounts.iter().map(|account| account.name().to_owned());
    let mut groups = Vec::new();
    for name in personal_names.chain(group_names.iter().cloned()) {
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
    use transition_core_entry::content::Content;
    use transition_core_entry::entry::Entry;

    use crate::boot_record::BootRecord;
    use crate::boot_record::files::Files;
    use crate::boot_record::files::parts::FilesParts;
    use crate::boot_record::menu::Menu as RecordMenu;
    use crate::boot_record::menu::parts::MenuParts as RecordMenuParts;
    use crate::boot_record::parts::BootRecordParts;
    use crate::fixture;
    use crate::fixture::record_reader::RecordReaderFixture;

    #[test]
    fn an_activation_writes_the_personal_group_every_declared_group_and_every_group_of_a_membership()
     {
        let records = fixture::records_factory("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let groups = transition.account_database.groups();
        let personal_group = DatabaseGroup::from(DatabaseGroupParts {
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
        assert_eq!(groups, vec![personal_group, input, wheel]);
    }

    #[test]
    fn an_activation_places_the_entries_realizes_the_accounts_and_marks_the_generation() {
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
        records.insert_entries("/nix/store/a-generation/configuration.json", entries);
        let mut transition = fixture::transition_factory(records);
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
    fn an_activation_removes_a_file_the_generation_no_longer_states_and_keeps_a_directory() {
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
    fn an_activation_removes_before_it_places_and_places_parents_first() {
        let records = fixture::records_factory("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let motd = fixture::file_factory("/etc/motd", "/nix/store/a-motd");
        transition.state_store.push_managed_entry(motd);

        let outcome = transition.try_activate("/nix/store/b-generation");

        let operations = transition.file_system.operations();
        let expectation = vec![
            "remove /etc/motd",
            "place /etc/hostname",
            "place /root",
            "place /usr/bin",
            "place /usr/bin/env",
            "place /usr/bin/sh",
        ];
        assert_eq!(outcome, Ok(()));
        assert_eq!(operations, expectation);
    }

    #[test]
    fn an_activation_of_a_link_already_in_place_places_nothing_for_it() {
        let records = fixture::records_factory("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let hostname = fixture::link_factory("/etc/hostname", "/nix/store/b-generation/hostname");
        transition.file_system.insert_entry(hostname);

        let outcome = transition.try_activate("/nix/store/b-generation");

        let operations = transition.file_system.operations();
        assert_eq!(outcome, Ok(()));
        assert!(!operations.contains(&"place /etc/hostname".to_owned()));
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
            "entry cymenixos 2 desktop /boot/cymenixos/b-generation/desktop/kernel init=/nix/store/b-generation/flavors/desktop/activation\n",
            "entry cymenixos 2 gaming /boot/cymenixos/b-generation/gaming/kernel init=/nix/store/b-generation/flavors/gaming/activation\n",
            "entry cymenixos 1 of 2 desktop /boot/cymenixos/a-generation/desktop/kernel init=/nix/store/a-generation/flavors/desktop/activation\n",
            "entry cymenixos 1 of 2 gaming /boot/cymenixos/a-generation/gaming/kernel init=/nix/store/a-generation/flavors/gaming/activation\n",
        );
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(
            texts.get("/boot/grub/grub.cfg").map(String::as_str),
            Some(expectation)
        );
    }

    #[test]
    fn a_boot_installs_the_kernel_and_the_initramfs_of_every_flavor_in_a_directory_of_its_own() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let copies = transition.file_system.copies();
        let expectation = vec![
            "/nix/store/a-generation/flavors/desktop/kernel /boot/cymenixos/a-generation/desktop/kernel",
            "/nix/store/a-generation/flavors/desktop/initramfs /boot/cymenixos/a-generation/desktop/initramfs",
            "/nix/store/a-generation/flavors/gaming/kernel /boot/cymenixos/a-generation/gaming/kernel",
            "/nix/store/a-generation/flavors/gaming/initramfs /boot/cymenixos/a-generation/gaming/initramfs",
        ];
        assert_eq!(outcome, Ok(()));
        assert_eq!(copies, expectation);
    }

    #[test]
    fn a_boot_below_a_root_places_the_boot_files_and_the_menu_below_that_root() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        let maybe_path = Some("/mnt".to_owned());
        let root = MachineRoot::from(maybe_path);
        let transition = fixture::rooted_transition_factory(records, root);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let copies = transition.file_system.copies();
        let texts = transition.file_system.texts();
        let copy_expectation = vec![
            "/nix/store/a-generation/flavors/desktop/kernel /mnt/boot/cymenixos/a-generation/desktop/kernel",
            "/nix/store/a-generation/flavors/desktop/initramfs /mnt/boot/cymenixos/a-generation/desktop/initramfs",
            "/nix/store/a-generation/flavors/gaming/kernel /mnt/boot/cymenixos/a-generation/gaming/kernel",
            "/nix/store/a-generation/flavors/gaming/initramfs /mnt/boot/cymenixos/a-generation/gaming/initramfs",
        ];
        let menu_expectation = concat!(
            "set timeout=1\n",
            "entry cymenixos 1 desktop /boot/cymenixos/a-generation/desktop/kernel init=/nix/store/a-generation/flavors/desktop/activation\n",
            "entry cymenixos 1 gaming /boot/cymenixos/a-generation/gaming/kernel init=/nix/store/a-generation/flavors/gaming/activation\n",
        );
        assert_eq!(outcome, Ok(()));
        assert_eq!(copies, copy_expectation);
        assert_eq!(
            texts.get("/mnt/boot/grub/grub.cfg").map(String::as_str),
            Some(menu_expectation)
        );
    }

    #[test]
    fn a_boot_follows_the_plan_boot_of_the_default_flavor_of_the_newest_generation() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "b");
        let transition = fixture::transition_factory(records);
        let first = transition.try_boot("/nix/store/a-generation");

        let second = transition.try_boot("/nix/store/b-generation");

        let plans = transition.plan_runner.plans();
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(
            plans,
            vec![
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/b-generation/flavors/desktop/boot",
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
        records.insert_flavor_record("/nix/store/b-generation/flavors.json", flavor_record_parts);
        let gaming_menu_parts = RecordMenuParts {
            path: "/boot/grub/gaming.cfg".to_owned(),
            header: "set timeout=5\n".to_owned(),
            entry_template: "gaming @title@ @parameters@\n".to_owned(),
        };
        let gaming_files_parts = FilesParts {
            directory: "/boot/cymenixos".to_owned(),
            mount_point: "/".to_owned(),
        };
        let gaming_record_parts = BootRecordParts {
            kernel: "/nix/store/b-generation/flavors/gaming/kernel".to_owned(),
            initramfs: "/nix/store/b-generation/flavors/gaming/initramfs".to_owned(),
            parameters: vec!["mitigations=off".to_owned()],
            menu: RecordMenu::from(gaming_menu_parts),
            files: Files::from(gaming_files_parts),
        };
        let gaming_record = BootRecord::from(gaming_record_parts);
        records.insert_boot_record(
            "/nix/store/b-generation/flavors/gaming/boot.json",
            gaming_record,
        );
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
        records.insert_flavor_record("/nix/store/a-generation/flavors.json", flavor_record_parts);
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_boot("/nix/store/a-generation");

        let expectation = Err(Error::Record {
            path: "/nix/store/a-generation/flavors.json".to_owned(),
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
    fn a_switch_keeps_the_flavor_that_runs_now_and_follows_its_plan() {
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation("/nix/store/a-generation", "a");
        records.insert_machine_generation("/nix/store/b-generation", "a");
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation/flavors/gaming");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let generations = transition.profile_store.generations();
        let plans = transition.plan_runner.plans();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(generations, vec!["/nix/store/b-generation"]);
        assert_eq!(
            plans,
            vec![
                "/nix/store/b-generation/flavors/desktop/boot",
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
        records.insert_flavor_record("/nix/store/b-generation/flavors.json", flavor_record_parts);
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation/flavors/gaming");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let plans = transition.plan_runner.plans();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(
            plans,
            vec![
                "/nix/store/b-generation/flavors/desktop/boot",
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
        records.insert_flavor_record("/nix/store/b-generation/flavors.json", flavor_record_parts);
        let boot_record = fixture::boot_record_factory("/nix/store/b-generation/flavors/desktop");
        records.insert_boot_record(
            "/nix/store/b-generation/flavors/desktop/boot.json",
            boot_record,
        );
        let manifest = fixture::manifest_factory("b");
        records.insert_manifest(
            "/nix/store/b-generation/flavors/desktop/manifest.json",
            manifest,
        );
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

        let plans = transition.plan_runner.plans();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(outcome, Ok(Cost::Activation));
        assert_eq!(
            plans,
            vec![
                "/nix/store/a-generation/flavors/desktop/boot",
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

        let plans = transition.plan_runner.plans();
        let current = transition.state_store.maybe_current_generation();
        assert_eq!(first_boot, Ok(()));
        assert_eq!(second_boot, Ok(()));
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(
            plans,
            vec![
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/b-generation/flavors/desktop/boot",
                "/nix/store/a-generation/flavors/desktop/boot",
                "/nix/store/a-generation/flavors/gaming/switch",
            ]
        );
        assert_eq!(
            current.as_deref(),
            Some("/nix/store/a-generation/flavors/gaming")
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
}
