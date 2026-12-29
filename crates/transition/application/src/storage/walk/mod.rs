pub(crate) mod closing;
pub(crate) mod container_owner;
pub(crate) mod container_settling;
pub(crate) mod disk_location;
pub(crate) mod encryption_creation;
pub(crate) mod file_system_mount;
pub(crate) mod layer_kind;
pub(crate) mod layer_settling;
pub(crate) mod parts;
pub(crate) mod settlement_task;
pub(crate) mod table_inspection;
pub(crate) mod unlocked;

use std::collections::BTreeMap;

use transition_core_storage_arrangement::comparison::Comparison;
use transition_core_storage_arrangement::observation::Observation;
use transition_core_storage_arrangement::state::State;
use transition_core_storage_arrangement::verdict::Verdict;
use transition_core_storage_layer::action::Action;
use transition_core_storage_layer::combination::Combination;
use transition_core_storage_layer::growth_mode::GrowthMode;
use transition_core_storage_layer::layer_state::LayerState;
use transition_core_storage_layer::layer_state::reachability::Reachability;
use transition_core_storage_layer::migration_admission::MigrationAdmission;
use transition_core_storage_layer::phase::Phase;
use transition_core_storage_layer::settlement_rule::SettlementRule;
use transition_core_storage_layer::settlement_rule::approach::Approach;
use transition_core_storage_layer::settlement_rule::finding_parts::FindingParts;

use crate::Error;
use crate::error::storage_error;
use crate::port::storage::content_reader::ContentReader;
use crate::port::storage::disk_finder::DiskFinder;
use crate::port::storage::key_store::KeyStore;
use crate::port::storage::layer_tool::LayerTool;
use crate::port::storage::mount_table::MountTable;
use crate::port::storage::partition_table::PartitionTable;
use crate::port::storage::report_sink::ReportSink;
use crate::port::storage::signature_eraser::SignatureEraser;
use crate::port::storage::tree_copy::TreeCopy;
use crate::storage::arrangement::layout::Layout;
use crate::storage::arrangement::layout::parts::LayoutParts;
use crate::storage::arrangement::layout::source::LayoutSource;
use crate::storage::composition::StorageComposition;
use crate::storage::declaration::Declaration;
use crate::storage::declaration::boot_code::disk_code::DiskCode;
use crate::storage::declaration::container::Container;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::file_system::FileSystem;
use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::opening::Opening;
use crate::storage::declaration::partition_index::PartitionIndex;
use crate::storage::declaration::partition_layer::PartitionLayer;
use crate::storage::declaration::pool::Pool;
use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::replication::Replication;
use crate::storage::declaration::role::Role;
use crate::storage::declaration::role_table::RoleTable;
use crate::storage::declaration::serial::Serial;
use crate::storage::declaration::subpool::Subpool;
use crate::storage::declaration::tool::Tool;
use crate::storage::declaration::tools::Tools;
use crate::storage::declaration::volume::Volume;
use crate::storage::device_presence::DevicePresence;
use crate::storage::inventory::Inventory;
use crate::storage::key_choice::KeyChoice;
use crate::storage::key_presence::KeyPresence;
use crate::storage::layer::consent::Consent;
use crate::storage::layer::finding::Finding;
use crate::storage::layer::report::Report;
use crate::storage::layer::report::change::Change;
use crate::storage::mount_presence::MountPresence;
use crate::storage::partition::name::Name;
use crate::storage::report::report_entry::ReportEntry;
use crate::storage::report::report_entry::parts::ReportEntryParts;
use crate::storage::report::storage_report::StorageReport;
use crate::storage::report::subject::Subject;
use crate::storage::report_mode::ReportMode;
use crate::storage::storage_service::INSTALLATION_ROOT;
use crate::storage::storage_service::StorageService;
use crate::storage::table::Table;
use crate::storage::table::scheme::carrier::Carrier;
use crate::storage::table::scheme::slots::Slots;
use closing::Closing;
use container_owner::ContainerOwner;
use container_settling::ContainerSettling;
use disk_location::DiskLocation;
use encryption_creation::EncryptionCreation;
use file_system_mount::FileSystemMount;
use layer_kind::LayerKind;
use layer_settling::LayerSettling;
use parts::WalkParts;
use settlement_task::SettlementTask;
use table_inspection::TableInspection;
use unlocked::Unlocked;

const SYSTEM_PARTITION_DIRECTORY: &str = "/run/cymenixos/storage/system_partition";

pub(crate) struct Walk<'service, C: StorageComposition> {
    service: &'service StorageService<C>,
    declaration: &'service Declaration,
    key_choice: &'service KeyChoice,
    consents: &'service [Serial],
    phase: Phase,
    report_mode: ReportMode,
    entries: Vec<ReportEntry>,
    closings: Vec<Closing>,
    disks: BTreeMap<DiskLocation, DevicePath>,
    table_states: BTreeMap<DiskLocation, LayerState>,
    partition_sizes: BTreeMap<DevicePath, u64>,
    mounts: Vec<FileSystemMount>,
    encryption_creation: EncryptionCreation,
    creation_key: Option<String>,
}

impl<'service, C: StorageComposition> From<WalkParts<'service, C>> for Walk<'service, C> {
    fn from(parts: WalkParts<'service, C>) -> Self {
        let WalkParts {
            service,
            declaration,
            key_choice,
            consents,
            phase,
            report_mode,
        } = parts;
        Self {
            service,
            declaration,
            key_choice,
            consents,
            phase,
            report_mode,
            entries: Vec::new(),
            closings: Vec::new(),
            disks: BTreeMap::new(),
            table_states: BTreeMap::new(),
            partition_sizes: BTreeMap::new(),
            mounts: Vec::new(),
            encryption_creation: EncryptionCreation::Absence,
            creation_key: None,
        }
    }
}

fn device_arguments(devices: &[DevicePath]) -> Vec<String> {
    devices.iter().map(ToString::to_string).collect()
}

fn missing_tool(subject: &str, purpose: &str) -> Error {
    let description = format!("{subject} has no tool for its {purpose}");
    Error::StorageDeclaration { description }
}

impl<C: StorageComposition> Walk<'_, C> {
    pub(crate) fn storage_report(&self) -> StorageReport {
        StorageReport::from_iter(self.entries.iter().cloned())
    }

    pub(crate) fn encryption_creation(&self) -> EncryptionCreation {
        self.encryption_creation
    }

    pub(crate) fn try_walk_layers(&mut self) -> Result<(), Error> {
        let declaration = self.declaration;
        for pool in declaration.pools() {
            for role in pool.roles() {
                self.try_settle_table(pool, role)?;
            }
            for partition in pool.partitions() {
                self.try_settle_partition(pool, partition)?;
            }
        }
        Ok(())
    }

    pub(crate) fn try_finish(&mut self, result: Result<(), Error>) -> Result<(), Error> {
        let closing_result = self.try_close_openings();
        self.combined_result(result, closing_result)
    }

    pub(crate) fn try_finish_installation(
        &mut self,
        result: Result<(), Error>,
    ) -> Result<(), Error> {
        let unmount_result = self.try_unmount_tree(INSTALLATION_ROOT);
        let combined_result = self.combined_result(result, unmount_result);
        self.try_finish(combined_result)
    }

    fn combined_result(
        &self,
        result: Result<(), Error>,
        following_result: Result<(), Error>,
    ) -> Result<(), Error> {
        match (result, following_result) {
            (Err(error), Err(following_error)) => {
                let line = format!("error: {following_error}");
                self.service.report_sink().record_line(&line);
                Err(error)
            }
            (Err(error), Ok(())) | (Ok(()), Err(error)) => Err(error),
            (Ok(()), Ok(())) => Ok(()),
        }
    }

    fn try_unmount_tree(&self, path: &str) -> Result<(), Error> {
        let mount_table = self.service.mount_table();
        let presence = mount_table
            .try_read_mount_presence(path)
            .map_err(|error| storage_error("mount table", &error))?;
        if presence == MountPresence::Absence {
            return Ok(());
        }
        mount_table
            .try_unmount_tree(path)
            .map_err(|error| storage_error("mount table", &error))?;
        let line = format!("unmounted {path}");
        self.service.report_sink().record_line(&line);
        Ok(())
    }

    pub(crate) fn try_release_layers(&self) -> Result<(), Error> {
        if self.consents.is_empty() {
            return Ok(());
        }
        self.try_unmount_tree(SYSTEM_PARTITION_DIRECTORY)?;
        self.try_unmount_tree(INSTALLATION_ROOT)?;
        let mut closings = Vec::new();
        for pool in self.declaration.pools() {
            let overwrite_presence = pool
                .roles()
                .iter()
                .filter_map(|role| self.declaration.maybe_disk(role))
                .any(|disk| self.consents.contains(disk.serial()));
            if !overwrite_presence {
                continue;
            }
            for partition in pool.partitions() {
                let container = partition.container();
                let container_closings = self.layer_closings(container);
                closings.extend(container_closings);
            }
        }
        while let Some(closing) = closings.pop() {
            let Closing { tool, arguments } = closing;
            self.try_run(&tool, &arguments)?;
        }
        Ok(())
    }

    fn layer_closings(&self, container: &Container) -> Vec<Closing> {
        let unlocking_closing = self
            .declaration
            .maybe_unlocking()
            .and_then(|unlocking| unlocking.tools().maybe_closing());
        let mut closings = Vec::new();
        let mut containers = vec![container];
        while let Some(current) = containers.pop() {
            if let Some(tool) = unlocking_closing {
                for opening in current.openings() {
                    closings.push(Closing {
                        tool: tool.clone(),
                        arguments: vec![opening.mapper_name().to_string()],
                    });
                }
            }
            let Some(subpool) = current.maybe_subpool() else {
                continue;
            };
            if let Some(tool) = subpool.tools().maybe_closing() {
                closings.push(Closing {
                    tool: tool.clone(),
                    arguments: Vec::new(),
                });
            }
            let volume_containers = subpool.volumes().iter().map(Volume::container);
            containers.extend(volume_containers);
        }
        closings
    }

    fn try_close_openings(&mut self) -> Result<(), Error> {
        let mut first_error = None;
        while let Some(closing) = self.closings.pop() {
            let Closing { tool, arguments } = closing;
            let closing_result = self
                .service
                .layer_tool()
                .try_run_tool(&tool, &arguments)
                .map_err(|error| storage_error("layer tool", &error));
            if let Err(error) = closing_result {
                let line = format!("error: {error}");
                self.service.report_sink().record_line(&line);
                first_error.get_or_insert(error);
            }
        }
        first_error.map_or(Ok(()), Err)
    }

    fn record(&mut self, subject: &str, serial: &Serial, report: Report) {
        let parts = ReportEntryParts {
            subject: Subject::from(subject),
            serial: serial.clone(),
            report,
        };
        let entry = ReportEntry::from(parts);
        let printing = match self.report_mode {
            ReportMode::Every => true,
            ReportMode::Changes => {
                report.change() == Change::Alteration
                    || matches!(
                        report,
                        Report::Contradiction | Report::Locked | Report::Migration
                    )
            }
        };
        if printing {
            self.service.report_sink().record_entry(&entry);
        }
        self.entries.push(entry);
    }

    fn consent(&self, serial: &Serial) -> Consent {
        if self.consents.contains(serial) {
            Consent::Overwrite
        } else {
            Consent::Refusal
        }
    }

    fn try_disk_serial(&self, role: &Role) -> Result<Serial, Error> {
        let disk = self.declaration.maybe_disk(role).ok_or_else(|| {
            let description = format!("no disk states the role {role}");
            Error::StorageDeclaration { description }
        })?;
        Ok(disk.serial().clone())
    }

    fn try_role_table<'pool>(pool: &'pool Pool, role: &Role) -> Result<&'pool Table, Error> {
        pool.tables()
            .iter()
            .find(|role_table| role_table.role() == role)
            .map(RoleTable::table)
            .ok_or_else(|| {
                let description = format!("pool {} states no table for {role}", pool.name());
                Error::StorageDeclaration { description }
            })
    }

    fn try_settle_table(&mut self, pool: &Pool, role: &Role) -> Result<(), Error> {
        let disk = self.declaration.maybe_disk(role).ok_or_else(|| {
            let description = format!("no disk states the role {role}");
            Error::StorageDeclaration { description }
        })?;
        let device = self.service.try_find_disk(disk)?;
        let serial = disk.serial().clone();
        let table = Self::try_role_table(pool, role)?;
        let location = DiskLocation {
            pool: pool.name().clone(),
            role: role.clone(),
        };
        if table.scheme().carrier() == Carrier::Disk {
            self.disks.insert(location.clone(), device);
            self.table_states.insert(location, LayerState::Present);
            return Ok(());
        }
        let inspection = self.try_inspect_table(pool, role, &device, table)?;
        let parts = FindingParts {
            parent: LayerState::Present,
            phase: self.phase,
            finding: inspection.finding.into(),
            consent: self.consent(&serial).into(),
            growth_mode: GrowthMode::Absence,
            migration_admission: MigrationAdmission::Acceptance,
        };
        let settlement = SettlementRule.settle_finding(parts);
        self.try_perform_table_action(settlement.action(), pool, &device, table, inspection)?;
        if let Some(report) = settlement.maybe_report() {
            let subject = format!("pool {} disk {role}", pool.name());
            self.record(&subject, &serial, Report::from(report));
        }
        self.disks.insert(location.clone(), device);
        self.table_states.insert(location, settlement.state());
        Ok(())
    }

    fn try_inspect_table(
        &self,
        pool: &Pool,
        role: &Role,
        device: &DevicePath,
        table: &Table,
    ) -> Result<TableInspection, Error> {
        let signature = self
            .service
            .content_reader()
            .try_read_signature(device)
            .map_err(|error| storage_error("content reader", &error))?;
        let designation = table.scheme().designation().text();
        let Some(format) = signature.maybe_format() else {
            return Ok(TableInspection {
                finding: Finding::Absence,
                inventory: Inventory::Absence,
                absent_names: Vec::new(),
            });
        };
        if format.text() != designation {
            let line = format!("{} {role}: {device} contains {format}", pool.name());
            self.service.report_sink().record_line(&line);
            return Ok(TableInspection {
                finding: Finding::Contradiction,
                inventory: Inventory::Absence,
                absent_names: Vec::new(),
            });
        }
        let disk = self
            .service
            .partition_table()
            .try_read_disk(device)
            .map_err(|error| storage_error("partition table", &error))?;
        let inventory = self
            .service
            .partition_table()
            .try_read_inventory(device)
            .map_err(|error| storage_error("partition table", &error))?;
        let layout_parts = LayoutParts {
            table,
            disk,
            inventory: &inventory,
        };
        let source = LayoutSource::from(layout_parts);
        let comparison = Comparison::try_from(source.parts()).map_err(|error| {
            let description = format!("{} {role}: {error}", pool.name());
            Error::StorageDeclaration { description }
        })?;
        let mut absent_names = Vec::new();
        for observation in comparison.observations() {
            if observation.state() != State::Present {
                let line = format!("{} {role}: {observation}", pool.name());
                self.service.report_sink().record_line(&line);
            }
            if let Observation::Creation {
                name,
                state: State::Absent,
            } = observation
            {
                absent_names.push(Name::from(name.clone()));
            }
        }
        let finding = match comparison.verdict() {
            Verdict::Agreement => Finding::Presence,
            Verdict::Absence | Verdict::Incompleteness => Finding::Incompleteness,
            Verdict::Growth => Finding::Migration,
            Verdict::Contradiction => Finding::Contradiction,
        };
        Ok(TableInspection {
            finding,
            inventory,
            absent_names,
        })
    }

    fn try_write_table(
        &self,
        device: &DevicePath,
        table: &Table,
        inventory: &Inventory,
    ) -> Result<(), Error> {
        let partition_table = self.service.partition_table();
        let disk = partition_table
            .try_read_disk(device)
            .map_err(|error| storage_error("partition table", &error))?;
        let blueprint = LayoutParts {
            table,
            disk,
            inventory,
        };
        let layout = Layout::try_from(blueprint).map_err(|error| {
            let description = format!("{device}: {error}");
            Error::StorageDeclaration { description }
        })?;
        partition_table
            .try_write_layout(device, &layout)
            .map_err(|error| storage_error("partition table", &error))
    }

    fn try_erase_partitions(
        &self,
        pool: &Pool,
        device: &DevicePath,
        names: &[Name],
    ) -> Result<(), Error> {
        for partition in pool.partitions() {
            let name = Name::from(partition.name().text());
            if !names.contains(&name) {
                continue;
            }
            let partition_device = self.service.try_find_partition(device, partition.index())?;
            self.try_erase_device(&partition_device)?;
        }
        Ok(())
    }

    fn try_entry_index(position: usize) -> Result<PartitionIndex, Error> {
        let count = u64::try_from(position).map_err(|error| {
            let description = format!("partition {position}: {error}");
            Error::StorageDeclaration { description }
        })?;
        Ok(PartitionIndex::from(count))
    }

    fn try_erase_device(&self, device: &DevicePath) -> Result<(), Error> {
        self.service
            .signature_eraser()
            .try_erase_signatures(device)
            .map_err(|error| storage_error("signature eraser", &error))
    }

    fn try_note_partition_sizes(
        &mut self,
        device: &DevicePath,
        inventory: &Inventory,
    ) -> Result<(), Error> {
        for entry in inventory.entries() {
            let index = Self::try_entry_index(entry.position())?;
            let partition_device = self.service.try_find_partition(device, index)?;
            let sector_count = self
                .service
                .disk_finder()
                .try_read_sector_count(&partition_device)
                .map_err(|error| storage_error("disk finder", &error))?;
            self.partition_sizes.insert(partition_device, sector_count);
        }
        Ok(())
    }

    fn try_perform_table_action(
        &mut self,
        action: Action,
        pool: &Pool,
        device: &DevicePath,
        table: &Table,
        inspection: TableInspection,
    ) -> Result<(), Error> {
        let TableInspection {
            inventory,
            absent_names,
            ..
        } = inspection;
        match action {
            Action::Creation => self.try_write_table(device, table, &Inventory::Absence),
            Action::Completion => {
                self.try_write_table(device, table, &inventory)?;
                self.try_erase_partitions(pool, device, &absent_names)
            }
            Action::Migration => {
                self.try_note_partition_sizes(device, &inventory)?;
                self.try_write_table(device, table, &inventory)
            }
            Action::Overwrite => {
                for entry in inventory.entries() {
                    let index = Self::try_entry_index(entry.position())?;
                    let partition_device = self.service.try_find_partition(device, index)?;
                    self.try_erase_device(&partition_device)?;
                }
                self.try_erase_device(device)?;
                self.try_write_table(device, table, &Inventory::Absence)?;
                let names: Vec<Name> = table
                    .partitions()
                    .iter()
                    .map(|partition| partition.name().clone())
                    .collect();
                self.try_erase_partitions(pool, device, &names)
            }
            Action::Inaction | Action::Probe | Action::Growth => Ok(()),
        }
    }

    fn try_find_partition_device(
        &self,
        pool: &Pool,
        role: &Role,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<DevicePath, Error> {
        let table = Self::try_role_table(pool, role)?;
        match table.scheme().carrier() {
            Carrier::Disk => Ok(disk.clone()),
            Carrier::Table => self.service.try_find_partition(disk, index),
        }
    }

    fn try_settle_partition(
        &mut self,
        pool: &Pool,
        partition: &PartitionLayer,
    ) -> Result<(), Error> {
        let roles = pool.roles();
        let Some(first_role) = roles.first() else {
            return Ok(());
        };
        let states: Vec<LayerState> = roles
            .iter()
            .map(|role| {
                let location = DiskLocation {
                    pool: pool.name().clone(),
                    role: role.clone(),
                };
                self.table_states
                    .get(&location)
                    .copied()
                    .unwrap_or(LayerState::Unknown)
            })
            .collect();
        let mut state = Combination.combine_states(&states);
        let first_location = DiskLocation {
            pool: pool.name().clone(),
            role: first_role.clone(),
        };
        let first_disk = self.disks.get(&first_location).cloned();
        let index = partition.index();
        if let (LayerState::Incomplete, Some(disk)) = (state, &first_disk) {
            let presence = self
                .service
                .disk_finder()
                .try_read_partition_presence(disk, index)
                .map_err(|error| storage_error("disk finder", &error))?;
            if presence == DevicePresence::Absence {
                state = LayerState::Missing;
            }
        }
        let mut devices = Vec::new();
        if state.reachability() == Reachability::Reachable {
            for role in roles {
                let location = DiskLocation {
                    pool: pool.name().clone(),
                    role: role.clone(),
                };
                let Some(disk) = self.disks.get(&location) else {
                    continue;
                };
                let partition_device = self.try_find_partition_device(pool, role, disk, index)?;
                devices.push(partition_device);
            }
        }
        if state == LayerState::Grown {
            state = self.try_refine_growth(&devices)?;
        }
        let serial = self.try_disk_serial(first_role)?;
        let location = format!("{}.{}", pool.name(), partition.name());
        let settling = ContainerSettling {
            pool,
            owner: ContainerOwner::Partition,
            location,
            serial,
            parent: state,
            devices,
            container: partition.container(),
        };
        self.try_settle_containers(settling)
    }

    fn try_settle_containers(&mut self, settling: ContainerSettling<'_>) -> Result<(), Error> {
        let mut tasks = vec![SettlementTask::Container { settling }];
        while let Some(task) = tasks.pop() {
            match task {
                SettlementTask::Container {
                    settling: task_settling,
                } => {
                    self.try_settle_container(task_settling, &mut tasks)?;
                }
                SettlementTask::Volume {
                    pool,
                    location,
                    serial,
                    parent,
                    volume,
                } => {
                    let volume_settling =
                        self.try_settle_volume(pool, location, serial, parent, volume)?;
                    tasks.push(SettlementTask::Container {
                        settling: volume_settling,
                    });
                }
                SettlementTask::FileSystem {
                    pool,
                    owner,
                    location,
                    parent,
                    devices,
                    file_system,
                } => {
                    let replication = match owner {
                        ContainerOwner::Partition => file_system.replication(),
                        ContainerOwner::Volume => Replication::First,
                    };
                    self.try_settle_container_file_system(
                        pool,
                        replication,
                        &location,
                        parent,
                        &devices,
                        file_system,
                    )?;
                }
            }
        }
        Ok(())
    }

    fn try_settle_container<'declaration>(
        &mut self,
        settling: ContainerSettling<'declaration>,
        tasks: &mut Vec<SettlementTask<'declaration>>,
    ) -> Result<(), Error> {
        let ContainerSettling {
            pool,
            owner,
            location,
            serial,
            parent,
            devices,
            container,
        } = settling;
        let unlocked =
            self.try_open_container(pool, owner, &location, parent, devices, container)?;
        let Unlocked {
            state,
            devices: opened_devices,
        } = unlocked;
        if let Some(file_system) = container.maybe_file_system() {
            tasks.push(SettlementTask::FileSystem {
                pool,
                owner,
                location: location.clone(),
                parent: state,
                devices: opened_devices.clone(),
                file_system,
            });
        }
        if let Some(subpool) = container.maybe_subpool() {
            let subpool_state =
                self.try_settle_subpool(&location, &serial, state, &opened_devices, subpool)?;
            for volume in subpool.volumes().iter().rev() {
                tasks.push(SettlementTask::Volume {
                    pool,
                    location: format!("{location}.{}", volume.name()),
                    serial: serial.clone(),
                    parent: subpool_state,
                    volume,
                });
            }
        }
        Ok(())
    }

    fn try_open_container(
        &mut self,
        pool: &Pool,
        owner: ContainerOwner,
        location: &str,
        parent: LayerState,
        devices: Vec<DevicePath>,
        container: &Container,
    ) -> Result<Unlocked, Error> {
        let openings = container.openings();
        if openings.is_empty() {
            return Ok(Unlocked {
                state: parent,
                devices,
            });
        }
        let roles = pool.roles();
        let copy_roles = match owner {
            ContainerOwner::Partition => roles,
            ContainerOwner::Volume => roles.get(..1).unwrap_or_default(),
        };
        let file_system_shrinkage = container
            .maybe_file_system()
            .and_then(|file_system| file_system.tools().maybe_shrinkage())
            .or_else(|| container.maybe_shrinkage())
            .cloned();
        let mut copy_states = Vec::new();
        let mut opened_devices = Vec::new();
        for (index, opening) in openings.iter().enumerate() {
            let Some(role) = copy_roles.get(index) else {
                continue;
            };
            let copy_devices: Vec<DevicePath> =
                devices.iter().skip(index).take(1).cloned().collect();
            let copy_location = if openings.len() > 1 {
                format!("{location} {role}")
            } else {
                location.to_owned()
            };
            let copy_serial = self.try_disk_serial(role)?;
            let unlocked = self.try_settle_unlocking(
                &copy_location,
                &copy_serial,
                parent,
                copy_devices,
                opening,
                file_system_shrinkage.clone(),
            )?;
            copy_states.push(unlocked.state);
            opened_devices.extend(unlocked.devices);
        }
        Ok(Unlocked {
            state: Combination.combine_states(&copy_states),
            devices: opened_devices,
        })
    }

    fn try_settle_volume<'declaration>(
        &mut self,
        pool: &'declaration Pool,
        location: String,
        serial: Serial,
        parent: LayerState,
        volume: &'declaration Volume,
    ) -> Result<ContainerSettling<'declaration>, Error> {
        let devices = vec![volume.device().clone()];
        let settling = LayerSettling {
            subject: format!("volume {location}"),
            serial: serial.clone(),
            parent,
            tools: volume.tools(),
            devices: devices.clone(),
            growth_mode: GrowthMode::Absence,
            kind: LayerKind::Volume,
        };
        let state = self.try_settle_layer(&settling)?;
        Ok(ContainerSettling {
            pool,
            owner: ContainerOwner::Volume,
            location,
            serial,
            parent: state,
            devices,
            container: volume.container(),
        })
    }

    fn try_refine_growth(&self, devices: &[DevicePath]) -> Result<LayerState, Error> {
        let Some(device) = devices.first() else {
            return Ok(LayerState::Grown);
        };
        let sector_count = self
            .service
            .disk_finder()
            .try_read_sector_count(device)
            .map_err(|error| storage_error("disk finder", &error))?;
        if self.partition_sizes.get(device) == Some(&sector_count) {
            Ok(LayerState::Present)
        } else {
            Ok(LayerState::Grown)
        }
    }

    fn try_settle_unlocking(
        &mut self,
        location: &str,
        serial: &Serial,
        parent: LayerState,
        devices: Vec<DevicePath>,
        opening: &Opening,
        shrinkage: Option<Tool>,
    ) -> Result<Unlocked, Error> {
        let declaration = self.declaration;
        let unlocking = declaration.maybe_unlocking().ok_or_else(|| {
            let description = format!("{location} is encrypted, no unlocking states how");
            Error::StorageDeclaration { description }
        })?;
        let subject = format!("unlocking {location}");
        let first_devices: Vec<DevicePath> = devices.iter().take(1).cloned().collect();
        let settling = LayerSettling {
            subject: subject.clone(),
            serial: serial.clone(),
            parent,
            tools: unlocking.tools(),
            devices: first_devices.clone(),
            growth_mode: GrowthMode::Deferral,
            kind: LayerKind::Encryption { shrinkage },
        };
        let mut state = self.try_settle_layer(&settling)?;
        if state == LayerState::Missing && self.phase == Phase::Inspection {
            self.encryption_creation = EncryptionCreation::Presence;
        }
        if matches!(
            state,
            LayerState::Present | LayerState::Fresh | LayerState::Grown
        ) {
            state = self.try_open_unlocking(
                &subject,
                serial,
                state,
                &first_devices,
                opening,
                unlocking.tools(),
            )?;
        }
        if state == LayerState::Growth || state.reachability() == Reachability::Unreachable {
            return Ok(Unlocked { state, devices });
        }
        let opened_devices = vec![opening.device().clone()];
        Ok(Unlocked {
            state,
            devices: opened_devices,
        })
    }

    fn try_select_key(&self) -> Result<Option<String>, Error> {
        if let Some(key_file) = &self.key_choice.key_file {
            return Ok(Some(key_file.clone()));
        }
        if let Some(passphrase_file) = &self.key_choice.passphrase_file {
            return Ok(Some(passphrase_file.clone()));
        }
        let key_presence = self
            .service
            .key_store()
            .try_read_key()
            .map_err(|error| storage_error("key store", &error))?;
        match key_presence {
            KeyPresence::Presence { path } => Ok(Some(path)),
            KeyPresence::Absence => Ok(None),
        }
    }

    fn try_open_unlocking(
        &mut self,
        subject: &str,
        serial: &Serial,
        state: LayerState,
        devices: &[DevicePath],
        opening: &Opening,
        tools: &Tools,
    ) -> Result<LayerState, Error> {
        let key = self.try_select_key()?;
        let mapper_presence = self
            .service
            .disk_finder()
            .try_read_device_presence(opening.device())
            .map_err(|error| storage_error("disk finder", &error))?;
        let mapper_name = opening.mapper_name().to_string();
        if mapper_presence == DevicePresence::Absence {
            let Some(key_path) = key.clone() else {
                self.record(subject, serial, Report::Locked);
                return Ok(LayerState::Locked);
            };
            let opening_tool = tools
                .maybe_opening()
                .ok_or_else(|| missing_tool(subject, "opening"))?;
            let mut arguments = device_arguments(devices);
            arguments.push(mapper_name.clone());
            arguments.push(key_path);
            self.try_run(opening_tool, &arguments)?;
            if let Some(closing_tool) = tools.maybe_closing() {
                self.closings.push(Closing {
                    tool: closing_tool.clone(),
                    arguments: vec![mapper_name.clone()],
                });
            }
        }
        if state == LayerState::Grown {
            let growth_tool = tools
                .maybe_growth()
                .ok_or_else(|| missing_tool(subject, "growth"))?;
            let mut arguments = vec![mapper_name];
            if let Some(key_path) = key {
                arguments.push(key_path);
            }
            self.try_run(growth_tool, &arguments)?;
            self.record(subject, serial, Report::Grown);
        }
        Ok(state)
    }

    fn try_settle_subpool(
        &mut self,
        location: &str,
        serial: &Serial,
        parent: LayerState,
        devices: &[DevicePath],
        subpool: &Subpool,
    ) -> Result<LayerState, Error> {
        let tools = subpool.tools();
        let growth_mode = match tools.maybe_growth() {
            Some(_) => GrowthMode::Program,
            None => GrowthMode::Absence,
        };
        let settling = LayerSettling {
            subject: format!("subpool {location}"),
            serial: serial.clone(),
            parent,
            tools,
            devices: devices.to_vec(),
            growth_mode,
            kind: LayerKind::Plain,
        };
        let former_presence = self.try_read_subpool_presence(subpool)?;
        let state = self.try_settle_layer(&settling)?;
        if state.reachability() == Reachability::Reachable
            && former_presence == DevicePresence::Absence
        {
            self.try_open_subpool(subpool)?;
        }
        Ok(state)
    }

    fn try_read_subpool_presence(&self, subpool: &Subpool) -> Result<DevicePresence, Error> {
        let Some(first_volume) = subpool.volumes().first() else {
            return Ok(DevicePresence::Presence);
        };
        self.service
            .disk_finder()
            .try_read_device_presence(first_volume.device())
            .map_err(|error| storage_error("disk finder", &error))
    }

    fn try_open_subpool(&mut self, subpool: &Subpool) -> Result<(), Error> {
        let presence = self.try_read_subpool_presence(subpool)?;
        let tools = subpool.tools();
        if let Some(opening_tool) = tools.maybe_opening()
            && presence == DevicePresence::Absence
        {
            self.try_run(opening_tool, &[])?;
        }
        if let Some(closing_tool) = tools.maybe_closing() {
            self.closings.push(Closing {
                tool: closing_tool.clone(),
                arguments: Vec::new(),
            });
        }
        Ok(())
    }

    fn try_settle_container_file_system(
        &mut self,
        pool: &Pool,
        replication: Replication,
        location: &str,
        parent: LayerState,
        devices: &[DevicePath],
        file_system: &FileSystem,
    ) -> Result<(), Error> {
        match replication {
            Replication::First => {
                let subject = format!("file system {location}");
                let first_devices: Vec<DevicePath> = devices.iter().take(1).cloned().collect();
                let Some(first_role) = pool.roles().first() else {
                    return Ok(());
                };
                let serial = self.try_disk_serial(first_role)?;
                self.try_settle_file_system(&subject, &serial, parent, &first_devices, file_system)
            }
            Replication::Every => {
                for (index, role) in pool.roles().iter().enumerate() {
                    let subject = format!("file system {location} {role}");
                    let serial = self.try_disk_serial(role)?;
                    let copy_devices: Vec<DevicePath> =
                        devices.iter().skip(index).take(1).cloned().collect();
                    self.try_settle_file_system(
                        &subject,
                        &serial,
                        parent,
                        &copy_devices,
                        file_system,
                    )?;
                }
                Ok(())
            }
        }
    }

    fn try_settle_file_system(
        &mut self,
        subject: &str,
        serial: &Serial,
        parent: LayerState,
        devices: &[DevicePath],
        file_system: &FileSystem,
    ) -> Result<(), Error> {
        let tools = file_system.tools();
        let growth_mode = match tools.maybe_growth() {
            Some(_) => GrowthMode::Program,
            None => GrowthMode::Absence,
        };
        let settling = LayerSettling {
            subject: subject.to_owned(),
            serial: serial.clone(),
            parent,
            tools,
            devices: devices.to_vec(),
            growth_mode,
            kind: LayerKind::Plain,
        };
        self.try_settle_layer(&settling)?;
        let (Some(device), Some(mount_tool)) = (devices.first(), tools.maybe_mount()) else {
            return Ok(());
        };
        for mount_point in file_system.mount_points() {
            let known = self
                .mounts
                .iter()
                .any(|mount| mount.mount_point == *mount_point);
            if known {
                continue;
            }
            self.mounts.push(FileSystemMount {
                mount_point: mount_point.clone(),
                tool: mount_tool.clone(),
                device: device.clone(),
            });
        }
        Ok(())
    }

    fn try_settle_layer(&mut self, settling: &LayerSettling<'_>) -> Result<LayerState, Error> {
        let approach = SettlementRule.decide_approach(settling.parent, self.phase);
        let settlement = match approach {
            Approach::Conclusion { settlement } => settlement,
            Approach::Probe => {
                let finding = self.try_probe(settling)?;
                let parts = FindingParts {
                    parent: settling.parent,
                    phase: self.phase,
                    finding: finding.into(),
                    consent: self.consent(&settling.serial).into(),
                    growth_mode: settling.growth_mode,
                    migration_admission: settling.kind.migration_admission(),
                };
                SettlementRule.settle_finding(parts)
            }
        };
        self.try_perform(settlement.action(), settling)?;
        if let Some(report) = settlement.maybe_report() {
            self.record(&settling.subject, &settling.serial, Report::from(report));
        }
        Ok(settlement.state())
    }

    fn try_probe(&self, settling: &LayerSettling<'_>) -> Result<Finding, Error> {
        if settling.kind == LayerKind::Volume && settling.tools.maybe_probe().is_none() {
            let Some(device) = settling.devices.first() else {
                return Ok(Finding::Absence);
            };
            let presence = self
                .service
                .disk_finder()
                .try_read_device_presence(device)
                .map_err(|error| storage_error("disk finder", &error))?;
            return Ok(match presence {
                DevicePresence::Presence => Finding::Presence,
                DevicePresence::Absence => Finding::Absence,
            });
        }
        let probe = settling
            .tools
            .maybe_probe()
            .ok_or_else(|| missing_tool(&settling.subject, "probe"))?;
        let mut arguments = device_arguments(&settling.devices);
        if let LayerKind::Encryption { .. } = settling.kind
            && let Some(key_path) = self.try_select_key()?
        {
            arguments.push(key_path);
        }
        self.service
            .layer_tool()
            .try_probe_layer(probe, &arguments)
            .map_err(|error| storage_error("layer tool", &error))
    }

    fn try_run(&self, tool: &Tool, arguments: &[String]) -> Result<(), Error> {
        self.service
            .layer_tool()
            .try_run_tool(tool, arguments)
            .map_err(|error| storage_error("layer tool", &error))
    }

    fn try_perform(&mut self, action: Action, settling: &LayerSettling<'_>) -> Result<(), Error> {
        match action {
            Action::Inaction | Action::Probe => Ok(()),
            Action::Creation | Action::Completion => self.try_create(settling),
            Action::Overwrite => {
                for device in &settling.devices {
                    self.try_erase_device(device)?;
                }
                self.try_create(settling)
            }
            Action::Growth => {
                let growth = settling
                    .tools
                    .maybe_growth()
                    .ok_or_else(|| missing_tool(&settling.subject, "growth"))?;
                let arguments = device_arguments(&settling.devices);
                self.try_run(growth, &arguments)
            }
            Action::Migration => self.try_migrate(settling),
        }
    }

    fn try_create(&mut self, settling: &LayerSettling<'_>) -> Result<(), Error> {
        match &settling.kind {
            LayerKind::Volume if settling.tools.maybe_creation().is_some() => {
                let creation = settling
                    .tools
                    .maybe_creation()
                    .ok_or_else(|| missing_tool(&settling.subject, "creation"))?;
                let arguments = device_arguments(&settling.devices);
                self.try_run(creation, &arguments)
            }
            LayerKind::Volume => {
                let Some(device) = settling.devices.first() else {
                    return Ok(());
                };
                let presence = self
                    .service
                    .disk_finder()
                    .try_read_device_presence(device)
                    .map_err(|error| storage_error("disk finder", &error))?;
                match presence {
                    DevicePresence::Presence => Ok(()),
                    DevicePresence::Absence => Err(Error::StorageVolumeAbsence {
                        device: device.to_string(),
                    }),
                }
            }
            LayerKind::Plain => {
                let creation = settling
                    .tools
                    .maybe_creation()
                    .ok_or_else(|| missing_tool(&settling.subject, "creation"))?;
                let arguments = device_arguments(&settling.devices);
                self.try_run(creation, &arguments)
            }
            LayerKind::Encryption { .. } => {
                let creation = settling
                    .tools
                    .maybe_creation()
                    .ok_or_else(|| missing_tool(&settling.subject, "creation"))?;
                let arguments = self.try_encryption_arguments(&settling.devices)?;
                self.try_run(creation, &arguments)
            }
        }
    }

    fn try_encryption_arguments(&mut self, devices: &[DevicePath]) -> Result<Vec<String>, Error> {
        let key = self.try_creation_key()?;
        let mut arguments = device_arguments(devices);
        arguments.push(key);
        if let Some(passphrase_file) = &self.key_choice.passphrase_file {
            arguments.push(passphrase_file.clone());
        }
        Ok(arguments)
    }

    fn try_creation_key(&mut self) -> Result<String, Error> {
        if let Some(key_file) = &self.key_choice.key_file {
            return Ok(key_file.clone());
        }
        let key_source_presence = self
            .declaration
            .maybe_unlocking()
            .and_then(|unlocking| unlocking.maybe_key_source())
            .is_some();
        if self.key_choice.passphrase_file.is_some() && !key_source_presence {
            return Ok(String::new());
        }
        if let Some(creation_key) = &self.creation_key {
            return Ok(creation_key.clone());
        }
        let key_store = self.service.key_store();
        let key_presence = key_store
            .try_read_key()
            .map_err(|error| storage_error("key store", &error))?;
        let key = match key_presence {
            KeyPresence::Presence { path } => path,
            KeyPresence::Absence => key_store
                .try_create_key()
                .map_err(|error| storage_error("key store", &error))?,
        };
        self.creation_key = Some(key.clone());
        Ok(key)
    }

    fn try_migrate(&mut self, settling: &LayerSettling<'_>) -> Result<(), Error> {
        let migration = settling
            .tools
            .maybe_migration()
            .ok_or_else(|| missing_tool(&settling.subject, "migration"))?;
        match &settling.kind {
            LayerKind::Encryption { shrinkage } => {
                let Some(device) = settling.devices.first() else {
                    return Ok(());
                };
                let shrinkage_tool =
                    shrinkage
                        .as_ref()
                        .ok_or_else(|| Error::StorageShrinkageAbsence {
                            device: device.to_string(),
                        })?;
                let overhead = self
                    .declaration
                    .maybe_unlocking()
                    .map_or(0, |unlocking| unlocking.overhead().byte_count());
                let shrinkage_arguments = vec![device.to_string(), overhead.to_string()];
                self.try_run(shrinkage_tool, &shrinkage_arguments)?;
                let arguments = self.try_encryption_arguments(&settling.devices)?;
                self.try_run(migration, &arguments)
            }
            LayerKind::Plain | LayerKind::Volume => {
                let arguments = device_arguments(&settling.devices);
                self.try_run(migration, &arguments)
            }
        }
    }

    pub(crate) fn try_mount_file_systems(&self) -> Result<(), Error> {
        let mut mounts = self.mounts.clone();
        mounts.sort_by(|left, right| left.mount_point.text().cmp(right.mount_point.text()));
        for mount in &mounts {
            let mount_point = mount.mount_point.text();
            let target = format!("{INSTALLATION_ROOT}{mount_point}");
            let presence = self
                .service
                .mount_table()
                .try_read_mount_presence(&target)
                .map_err(|error| storage_error("mount table", &error))?;
            if presence == MountPresence::Presence {
                continue;
            }
            let arguments = vec![
                mount.device.to_string(),
                INSTALLATION_ROOT.to_owned(),
                mount_point.to_owned(),
            ];
            self.try_run(&mount.tool, &arguments)?;
            let line = format!("mounted {mount_point} at {target}");
            self.service.report_sink().record_line(&line);
        }
        Ok(())
    }

    pub(crate) fn try_settle_root_layers(&mut self) -> Result<(), Error> {
        let declaration = self.declaration;
        let Some(root_pool) = declaration.maybe_root_pool() else {
            return Ok(());
        };
        let Some(first_role) = root_pool.roles().first() else {
            return Ok(());
        };
        let serial = self.try_disk_serial(first_role)?;
        for root_layer in declaration.root_layers() {
            let settling = LayerSettling {
                subject: root_layer.name().to_string(),
                serial: serial.clone(),
                parent: LayerState::Present,
                tools: root_layer.tools(),
                devices: vec![DevicePath::from(INSTALLATION_ROOT)],
                growth_mode: GrowthMode::Absence,
                kind: LayerKind::Plain,
            };
            self.try_settle_layer(&settling)?;
            if let Some(mount) = root_layer.tools().maybe_mount() {
                self.try_run(mount, &[INSTALLATION_ROOT.to_owned()])?;
            }
        }
        Ok(())
    }

    fn boot_pool_names(&self) -> Vec<PoolName> {
        let boot_code = self.declaration.boot_code();
        let mut names = Vec::new();
        if let Some(disk_code) = boot_code.maybe_disk() {
            names.push(disk_code.pool().clone());
        }
        if let Some(system_code) = boot_code.maybe_efi_system()
            && !names.contains(system_code.pool())
        {
            names.push(system_code.pool().clone());
        }
        names
    }

    fn try_boot_pool<'declaration>(
        declaration: &'declaration Declaration,
        name: &PoolName,
    ) -> Result<&'declaration Pool, Error> {
        declaration.maybe_pool(name).ok_or_else(|| {
            let description = format!("the boot code names the pool {name}, no pool has that name");
            Error::StorageDeclaration { description }
        })
    }

    fn try_boot_partition_index(pool: &Pool, name: &LayerName) -> Result<PartitionIndex, Error> {
        pool.partitions()
            .iter()
            .find(|partition| partition.name() == name)
            .map(PartitionLayer::index)
            .ok_or_else(|| {
                let description = format!(
                    "the boot code names the partition {name} of the pool {}, which has none",
                    pool.name()
                );
                Error::StorageDeclaration { description }
            })
    }

    pub(crate) fn try_find_boot_disks(&mut self) -> Result<(), Error> {
        let declaration = self.declaration;
        for pool_name in self.boot_pool_names() {
            let pool = Self::try_boot_pool(declaration, &pool_name)?;
            for role in pool.roles() {
                let disk = declaration.maybe_disk(role).ok_or_else(|| {
                    let description = format!("no disk states the role {role}");
                    Error::StorageDeclaration { description }
                })?;
                let device = self.service.try_find_disk(disk)?;
                let location = DiskLocation {
                    pool: pool.name().clone(),
                    role: role.clone(),
                };
                self.disks.insert(location, device);
            }
        }
        Ok(())
    }

    pub(crate) fn try_install_boot_code(&self, root: &str) -> Result<(), Error> {
        let boot_code = self.declaration.boot_code();
        if let Some(disk_code) = boot_code.maybe_disk() {
            let pool = Self::try_boot_pool(self.declaration, disk_code.pool())?;
            for role in pool.roles() {
                let location = DiskLocation {
                    pool: pool.name().clone(),
                    role: role.clone(),
                };
                let Some(disk) = self.disks.get(&location) else {
                    continue;
                };
                let table = Self::try_role_table(pool, role)?;
                self.try_write_disk_code(pool, disk, table, disk_code)?;
            }
        }
        if let Some(system_code) = boot_code.maybe_efi_system() {
            let pool = Self::try_boot_pool(self.declaration, system_code.pool())?;
            let index = Self::try_boot_partition_index(pool, system_code.partition())?;
            for role in pool.roles() {
                let location = DiskLocation {
                    pool: pool.name().clone(),
                    role: role.clone(),
                };
                let Some(disk) = self.disks.get(&location) else {
                    continue;
                };
                let device = self.try_find_partition_device(pool, role, disk, index)?;
                self.try_fill_system_partition(&device, system_code.tree().text())?;
            }
        }
        if let Some(tree) = boot_code.maybe_boot_tree() {
            let target = format!("{root}{}", boot_code.boot_mount_point());
            self.service
                .tree_copy()
                .try_write_tree(tree.text(), &target)
                .map_err(|error| storage_error("tree copy", &error))?;
        }
        Ok(())
    }

    fn try_write_disk_code(
        &self,
        pool: &Pool,
        disk: &DevicePath,
        table: &Table,
        disk_code: &DiskCode,
    ) -> Result<(), Error> {
        let partition_table = self.service.partition_table();
        let arguments = match disk_code.maybe_partition() {
            Some(partition_name) => {
                let index = Self::try_boot_partition_index(pool, partition_name)?;
                let extent = partition_table
                    .try_read_extent(disk, index)
                    .map_err(|error| storage_error("partition table", &error))?;
                vec![
                    disk.to_string(),
                    extent.start().to_string(),
                    extent.sector_count().to_string(),
                    index.to_string(),
                ]
            }
            None => match table.scheme().slots() {
                Slots::Bounded { .. } => {
                    let first = PartitionIndex::from(1);
                    let extent = partition_table
                        .try_read_extent(disk, first)
                        .map_err(|error| storage_error("partition table", &error))?;
                    let gap_sector_count = extent.start().saturating_sub(1);
                    vec![
                        disk.to_string(),
                        String::from("1"),
                        gap_sector_count.to_string(),
                        String::new(),
                    ]
                }
                Slots::Unbounded => return Ok(()),
            },
        };
        self.try_run(disk_code.tool(), &arguments)
    }

    fn try_fill_system_partition(&self, device: &DevicePath, tree: &str) -> Result<(), Error> {
        let mount_table = self.service.mount_table();
        mount_table
            .try_mount_system_partition(device, SYSTEM_PARTITION_DIRECTORY)
            .map_err(|error| storage_error("mount table", &error))?;
        let arrangement = self
            .service
            .tree_copy()
            .try_write_tree(tree, SYSTEM_PARTITION_DIRECTORY)
            .map_err(|error| storage_error("tree copy", &error));
        mount_table
            .try_unmount(SYSTEM_PARTITION_DIRECTORY)
            .map_err(|error| storage_error("mount table", &error))?;
        arrangement?;
        let line = format!("filled {device}");
        self.service.report_sink().record_line(&line);
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use domain_driven_design_application::command::SynchronousCommandHandler;

    use crate::fixture::storage::declaration_factory::STORAGE_SERIAL;
    use crate::fixture::storage::declaration_factory::encrypted_volume_declaration_factory;
    use crate::fixture::storage::declaration_factory::nested_declaration_factory;
    use crate::fixture::storage::declaration_factory::table_factory;
    use crate::fixture::storage::journal::StorageJournal;
    use crate::fixture::storage::service_fixture::STORAGE_GENERATION;
    use crate::fixture::storage::service_fixture::ServiceFixture;
    use crate::fixture::storage::service_fixture::ServiceFixtureParts;
    use crate::fixture::storage::world::StorageWorld;
    use crate::storage::closure_source::ClosureSource;
    use crate::storage::installation_request::InstallationRequest;
    use crate::storage::key_choice::KeyChoice;

    use super::*;

    fn installation_request() -> InstallationRequest {
        let key_choice = KeyChoice {
            key_file: Some(String::from("/run/key")),
            passphrase_file: None,
        };
        InstallationRequest {
            generation: STORAGE_GENERATION.to_owned(),
            key_choice,
            closure_directory: None,
            closure_source: ClosureSource::Store,
            declaration_directory: None,
            consents: Vec::new(),
            secrets: Vec::new(),
            copies: Vec::new(),
        }
    }

    fn fixture_factory(declaration: Declaration) -> ServiceFixture {
        let parts = ServiceFixtureParts {
            declaration,
            table: Some(table_factory()),
            world: StorageWorld::default(),
        };
        ServiceFixture::from(parts)
    }

    fn select_layer_runs(journal: &StorageJournal) -> Vec<&str> {
        journal
            .runs
            .iter()
            .map(String::as_str)
            .filter(|run| run.contains("-creation") || run.contains("-mount"))
            .collect()
    }

    fn select_creation_entries(journal: &StorageJournal) -> Vec<&str> {
        journal
            .entries
            .iter()
            .map(String::as_str)
            .filter(|entry| entry.starts_with("created ") && entry.contains("system."))
            .collect()
    }

    #[test]
    fn an_encrypted_volume_settles_its_subpool_and_its_file_system_on_the_opened_device() {
        let fixture = fixture_factory(encrypted_volume_declaration_factory());

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert_eq!(
            select_layer_runs(&journal),
            vec![
                "lvm-creation /dev/target1",
                "vault-creation /dev/mapper/system-vault",
                "unlocking-creation /dev/mapper/system-vault /run/key",
                "zfs-pool-creation /dev/mapper/system-disk-vault",
                "root-creation vault/root",
                "zfs-creation vault/root",
                "home-creation /dev/mapper/system-home",
                "unlocking-creation /dev/mapper/system-home /run/key",
                "ext4-creation /dev/mapper/system-disk-home",
                "zfs-mount vault/root /mnt /",
                "ext4-mount /dev/mapper/system-disk-home /mnt /home",
            ]
        );
        assert_eq!(
            select_creation_entries(&journal),
            vec![
                "created subpool system.disk",
                "created volume system.disk.vault",
                "created unlocking system.disk.vault",
                "created subpool system.disk.vault",
                "created volume system.disk.vault.root",
                "created file system system.disk.vault.root",
                "created volume system.disk.home",
                "created unlocking system.disk.home",
                "created file system system.disk.home",
            ]
        );
    }

    #[test]
    fn an_encryption_with_passphrases_and_no_key_source_receives_no_random_key() {
        let fixture = fixture_factory(encrypted_volume_declaration_factory());
        let request = InstallationRequest {
            key_choice: KeyChoice {
                key_file: None,
                passphrase_file: Some(String::from("/run/passphrases")),
            },
            ..installation_request()
        };

        let outcome = fixture.service.dispatch_command(request);

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        let creation_runs: Vec<&str> = journal
            .runs
            .iter()
            .map(String::as_str)
            .filter(|run| run.starts_with("unlocking-creation"))
            .collect();
        assert_eq!(
            creation_runs,
            vec![
                "unlocking-creation /dev/mapper/system-vault  /run/passphrases",
                "unlocking-creation /dev/mapper/system-home  /run/passphrases",
            ]
        );
    }

    #[test]
    fn an_installation_over_a_disk_releases_every_declared_layer_deepest_first_before_it_writes() {
        let world = StorageWorld {
            mounts: vec![String::from(INSTALLATION_ROOT)],
            ..StorageWorld::default()
        };
        let parts = ServiceFixtureParts {
            declaration: encrypted_volume_declaration_factory(),
            table: Some(table_factory()),
            world,
        };
        let fixture = ServiceFixture::from(parts);
        let request = InstallationRequest {
            consents: vec![Serial::from(STORAGE_SERIAL)],
            ..installation_request()
        };

        let outcome = fixture.service.dispatch_command(request);

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        let release_runs: Vec<&str> = journal.runs.iter().take(5).map(String::as_str).collect();
        assert_eq!(
            release_runs,
            vec![
                "unmount /mnt",
                "zfs-pool-closing ",
                "unlocking-closing system-disk-vault",
                "unlocking-closing system-disk-home",
                "lvm-closing ",
            ]
        );
        assert_eq!(
            journal.runs.last().map(String::as_str),
            Some("unmount /mnt")
        );
    }

    #[test]
    fn an_installation_that_overwrites_no_disk_releases_nothing() {
        let world = StorageWorld {
            mounts: vec![String::from(INSTALLATION_ROOT)],
            ..StorageWorld::default()
        };
        let parts = ServiceFixtureParts {
            declaration: encrypted_volume_declaration_factory(),
            table: Some(table_factory()),
            world,
        };
        let fixture = ServiceFixture::from(parts);

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        let closing_runs: Vec<&str> = journal
            .runs
            .iter()
            .map(String::as_str)
            .filter(|run| run.contains("-closing"))
            .collect();
        assert_eq!(closing_runs, Vec::<&str>::new());
        assert_ne!(
            journal.runs.first().map(String::as_str),
            Some("unmount /mnt")
        );
    }

    #[test]
    fn a_subpool_two_levels_deep_settles_before_the_next_volume_of_the_outer_subpool() {
        let fixture = fixture_factory(nested_declaration_factory());

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert_eq!(
            select_layer_runs(&journal),
            vec![
                "lvm-creation /dev/target1",
                "vault-creation /dev/mapper/system-vault",
                "middle-creation /dev/mapper/system-vault",
                "inner-creation /dev/mapper/middle-inner",
                "zfs-pool-creation /dev/mapper/middle-inner",
                "root-creation vault/root",
                "zfs-creation vault/root",
                "swap-creation /dev/mapper/system-swap",
                "ext4-creation /dev/mapper/system-swap",
                "zfs-mount vault/root /mnt /",
                "ext4-mount /dev/mapper/system-swap /mnt /swap",
            ]
        );
        assert_eq!(
            select_creation_entries(&journal),
            vec![
                "created subpool system.disk",
                "created volume system.disk.vault",
                "created subpool system.disk.vault",
                "created volume system.disk.vault.inner",
                "created subpool system.disk.vault.inner",
                "created volume system.disk.vault.inner.root",
                "created file system system.disk.vault.inner.root",
                "created volume system.disk.swap",
                "created file system system.disk.swap",
            ]
        );
    }
}
