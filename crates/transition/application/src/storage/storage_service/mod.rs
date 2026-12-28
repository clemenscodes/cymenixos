pub mod parts;

use domain_driven_design_application::application_service::ApplicationService;
use domain_driven_design_application::command::SynchronousCommandHandler;
use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::query::SynchronousQueryHandler;
use transition_core_storage_layer::phase::Phase;

use crate::Error;
use crate::error::storage_error;
use crate::port::storage::closure_store::ClosureStore;
use crate::port::storage::closure_supply::ClosureSupply;
use crate::port::storage::consent_source::ConsentSource;
use crate::port::storage::content_reader::ContentReader;
use crate::port::storage::declaration_source::DeclarationSource;
use crate::port::storage::disk_finder::DiskFinder;
use crate::port::storage::key_store::KeyStore;
use crate::port::storage::mount_table::MountTable;
use crate::port::storage::partition_table::PartitionTable;
use crate::port::storage::report_sink::ReportSink;
use crate::port::storage::tree_copy::CopyOwnership;
use crate::port::storage::tree_copy::TreeCopy;
use crate::storage::arrangement::layout::Layout;
use crate::storage::arrangement::layout::parts::LayoutParts;
use crate::storage::boot_code_request::BootCodeRequest;
use crate::storage::closure_source::ClosureSource;
use crate::storage::composition::StorageComposition;
use crate::storage::confirmation::Confirmation;
use crate::storage::declaration::Declaration;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::disk_declaration::DiskDeclaration;
use crate::storage::declaration::partition_index::PartitionIndex;
use crate::storage::declaration::serial::Serial;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::device_search::try_await_device;
use crate::storage::inspection_outcome::InspectionOutcome;
use crate::storage::inspection_request::InspectionRequest;
use crate::storage::installation_request::InstallationRequest;
use crate::storage::inventory::Inventory;
use crate::storage::key_choice::KeyChoice;
use crate::storage::key_presence::KeyPresence;
use crate::storage::layer::consent::Consent;
use crate::storage::loss::Loss;
use crate::storage::loss::parts::LossParts;
use crate::storage::migration_request::MigrationRequest;
use crate::storage::report::report_verdict::ReportVerdict;
use crate::storage::report::storage_report::StorageReport;
use crate::storage::report_mode::ReportMode;
use crate::storage::secret_copy::SecretCopy;
use crate::storage::table::scheme::carrier::Carrier;
use crate::storage::table_request::TableRequest;
use crate::storage::walk::Walk;
use crate::storage::walk::encryption_creation::EncryptionCreation;
use crate::storage::walk::parts::WalkParts;
use crate::transition::Transition;
use parts::StorageServiceParts;

pub const INSTALLATION_ROOT: &str = "/mnt";
const RUNNING_ROOT: &str = "";

pub struct StorageService<C: StorageComposition> {
    declaration_source: C::DeclarationSource,
    disk_finder: C::DiskFinder,
    partition_table: C::PartitionTable,
    content_reader: C::ContentReader,
    signature_eraser: C::SignatureEraser,
    layer_tool: C::LayerTool,
    consent_source: C::ConsentSource,
    key_store: C::KeyStore,
    closure_store: C::ClosureStore,
    closure_supply: C::ClosureSupply,
    mount_table: C::MountTable,
    tree_copy: C::TreeCopy,
    report_sink: C::ReportSink,
    transition: Transition<C>,
    clock: C::Clock,
}

impl<C: StorageComposition> Layer for StorageService<C> {
    type Layer = ApplicationLayer;
}

impl<C: StorageComposition> ApplicationService for StorageService<C> {}

impl<C: StorageComposition> From<StorageServiceParts<C>> for StorageService<C> {
    fn from(parts: StorageServiceParts<C>) -> Self {
        let StorageServiceParts {
            declaration_source,
            disk_finder,
            partition_table,
            content_reader,
            signature_eraser,
            layer_tool,
            consent_source,
            key_store,
            closure_store,
            closure_supply,
            mount_table,
            tree_copy,
            report_sink,
            transition,
            clock,
        } = parts;
        Self {
            declaration_source,
            disk_finder,
            partition_table,
            content_reader,
            signature_eraser,
            layer_tool,
            consent_source,
            key_store,
            closure_store,
            closure_supply,
            mount_table,
            tree_copy,
            report_sink,
            transition,
            clock,
        }
    }
}

impl<C: StorageComposition> StorageService<C> {
    pub(crate) fn try_read_declaration_presence(
        &self,
        generation: &str,
    ) -> Result<DeclarationPresence, Error> {
        self.declaration_source
            .try_read_declaration_presence(generation)
            .map_err(|error| storage_error("storage declaration", &error))
    }

    pub(crate) fn disk_finder(&self) -> &C::DiskFinder {
        &self.disk_finder
    }

    pub(crate) fn try_find_disk(&self, disk: &DiskDeclaration) -> Result<DevicePath, Error> {
        try_await_device(&self.clock, &|| self.disk_finder.try_find_disk(disk))
    }

    pub(crate) fn try_find_partition(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<DevicePath, Error> {
        try_await_device(&self.clock, &|| {
            self.disk_finder.try_find_partition(disk, index)
        })
    }

    pub(crate) fn partition_table(&self) -> &C::PartitionTable {
        &self.partition_table
    }

    pub(crate) fn content_reader(&self) -> &C::ContentReader {
        &self.content_reader
    }

    pub(crate) fn signature_eraser(&self) -> &C::SignatureEraser {
        &self.signature_eraser
    }

    pub(crate) fn layer_tool(&self) -> &C::LayerTool {
        &self.layer_tool
    }

    pub(crate) fn key_store(&self) -> &C::KeyStore {
        &self.key_store
    }

    pub(crate) fn mount_table(&self) -> &C::MountTable {
        &self.mount_table
    }

    pub(crate) fn tree_copy(&self) -> &C::TreeCopy {
        &self.tree_copy
    }

    pub(crate) fn report_sink(&self) -> &C::ReportSink {
        &self.report_sink
    }

    fn try_read_declaration(&self, generation: &str) -> Result<Declaration, Error> {
        self.declaration_source
            .try_read_declaration(generation)
            .map_err(|error| storage_error("storage declaration", &error))
    }

    fn walk<'service>(
        &'service self,
        declaration: &'service Declaration,
        key_choice: &'service KeyChoice,
        consents: &'service [Serial],
        phase: Phase,
    ) -> Walk<'service, C> {
        let report_mode = match phase {
            Phase::Inspection => ReportMode::Every,
            Phase::Creation | Phase::Migration => ReportMode::Changes,
        };
        let parts = WalkParts {
            service: self,
            declaration,
            key_choice,
            consents,
            phase,
            report_mode,
        };
        Walk::from(parts)
    }

    fn try_inspect(
        &self,
        declaration: &Declaration,
        key_choice: &KeyChoice,
        consents: &[Serial],
    ) -> Result<InspectionOutcome, Error> {
        let mut walk = self.walk(declaration, key_choice, consents, Phase::Inspection);
        let walk_result = walk.try_walk_layers();
        walk.try_finish(walk_result)?;
        let storage_report = walk.storage_report();
        let encryption_creation = walk.encryption_creation();
        Ok(InspectionOutcome {
            storage_report,
            encryption_creation,
        })
    }

    fn try_request_consents(
        &self,
        declaration: &Declaration,
        storage_report: &StorageReport,
        consents: &mut Vec<Serial>,
    ) -> Result<(), Error> {
        let serials = storage_report.contradicting_serials();
        for serial in &serials {
            let maybe_disk = declaration
                .disks()
                .iter()
                .find(|disk| disk.serial() == serial);
            let disk = maybe_disk.ok_or_else(|| {
                let description = format!("no disk states the serial {serial}");
                Error::StorageDeclaration { description }
            })?;
            let device = self.try_find_disk(disk)?;
            let disk_contents = self
                .content_reader
                .try_read_contents(&device)
                .map_err(|error| storage_error("content reader", &error))?;
            let loss_parts = LossParts {
                serial: serial.clone(),
                contents: disk_contents,
            };
            let loss = Loss::from(loss_parts);
            self.report_sink.record_loss(&loss);
            let consent = self
                .consent_source
                .try_request_consent(&loss)
                .map_err(|error| storage_error("consent source", &error))?;
            match consent {
                Consent::Overwrite => consents.push(serial.clone()),
                Consent::Refusal => {
                    let serial_texts = serials.iter().map(ToString::to_string).collect();
                    return Err(Error::StorageContradiction {
                        serials: serial_texts,
                    });
                }
            }
        }
        Ok(())
    }

    fn try_confirm_report(
        &self,
        declaration: &Declaration,
        key_choice: &KeyChoice,
        consents: &mut Vec<Serial>,
    ) -> Result<EncryptionCreation, Error> {
        let InspectionOutcome { storage_report, .. } =
            self.try_inspect(declaration, key_choice, consents)?;
        if storage_report.verdict() == ReportVerdict::Contradiction {
            self.try_request_consents(declaration, &storage_report, consents)?;
        }
        let InspectionOutcome {
            storage_report: confirmed_report,
            encryption_creation,
        } = self.try_inspect(declaration, key_choice, consents)?;
        match confirmed_report.verdict() {
            ReportVerdict::Contradiction => {
                let serials = confirmed_report
                    .contradicting_serials()
                    .iter()
                    .map(ToString::to_string)
                    .collect();
                Err(Error::StorageContradiction { serials })
            }
            ReportVerdict::Lock => Err(Error::StorageLock),
            ReportVerdict::Migration => Err(Error::StorageMigrationPending),
            ReportVerdict::Agreement | ReportVerdict::Change => Ok(encryption_creation),
        }
    }

    fn try_confirm_key_persistence(
        declaration: &Declaration,
        key_choice: &KeyChoice,
        encryption_creation: EncryptionCreation,
    ) -> Result<(), Error> {
        let key_source_presence = declaration
            .maybe_unlocking()
            .and_then(|unlocking| unlocking.maybe_key_source())
            .is_some();
        let persistence = key_source_presence
            || key_choice.passphrase_file.is_some()
            || key_choice.key_file.is_some();
        match encryption_creation {
            EncryptionCreation::Presence if !persistence => Err(Error::StorageKeyPersistence),
            EncryptionCreation::Presence | EncryptionCreation::Absence => Ok(()),
        }
    }

    fn try_write_key(
        &self,
        declaration: &Declaration,
        key_choice: &KeyChoice,
    ) -> Result<(), Error> {
        let maybe_key_source = declaration
            .maybe_unlocking()
            .and_then(|unlocking| unlocking.maybe_key_source());
        let Some(key_source) = maybe_key_source else {
            return Ok(());
        };
        let key = if let Some(key_file) = &key_choice.key_file {
            key_file.clone()
        } else {
            let key_presence = self
                .key_store
                .try_read_key()
                .map_err(|error| storage_error("key store", &error))?;
            match key_presence {
                KeyPresence::Presence { path } => path,
                KeyPresence::Absence => {
                    return Err(Error::StorageKeyAbsence {
                        key_source: key_source.to_string(),
                    });
                }
            }
        };
        let target = format!("{INSTALLATION_ROOT}{key_source}");
        self.tree_copy
            .try_write_secret(&key, &target)
            .map_err(|error| storage_error("tree copy", &error))?;
        let line = format!("key written at {key_source}");
        self.report_sink.record_line(&line);
        Ok(())
    }

    fn try_write_secrets(&self, secrets: &[SecretCopy]) -> Result<(), Error> {
        for secret in secrets {
            let target = format!("{INSTALLATION_ROOT}{}", secret.target);
            self.tree_copy
                .try_write_secret(&secret.source, &target)
                .map_err(|error| storage_error("tree copy", &error))?;
            let line = format!("secret written at {}", secret.target);
            self.report_sink.record_line(&line);
        }
        Ok(())
    }

    fn try_write_copies(&self, generation: &str, copies: &[SecretCopy]) -> Result<(), Error> {
        if copies.is_empty() {
            return Ok(());
        }
        let owners = self.transition.try_read_home_owners(generation)?;
        for copy in copies {
            let target = format!("{INSTALLATION_ROOT}{}", copy.target);
            let ownership = owners
                .iter()
                .filter(|owner| {
                    copy.target == owner.home
                        || copy.target.starts_with(&format!("{}/", owner.home))
                })
                .max_by_key(|owner| owner.home.len())
                .map_or(CopyOwnership::Source, |owner| CopyOwnership::Account {
                    identifier: owner.identifier,
                    home: format!("{INSTALLATION_ROOT}{}", owner.home),
                });
            self.tree_copy
                .try_copy_tree(&copy.source, &target, &ownership)
                .map_err(|error| storage_error("tree copy", &error))?;
            let line = format!("copy written at {}", copy.target);
            self.report_sink.record_line(&line);
        }
        Ok(())
    }

    fn try_install(&self, stated_request: &InstallationRequest) -> Result<StorageReport, Error> {
        let source_request = InstallationRequest {
            generation: self
                .transition
                .try_read_store_path(&stated_request.generation)?,
            closure_directory: stated_request
                .closure_directory
                .as_deref()
                .map(|directory| self.transition.try_read_store_path(directory))
                .transpose()?,
            ..stated_request.clone()
        };
        let request = &source_request;
        let declaration_location = request
            .declaration_directory
            .as_deref()
            .unwrap_or(&request.generation);
        let declaration = self.try_read_declaration(declaration_location)?;
        let mut consents = request.consents.clone();
        let encryption_creation =
            self.try_confirm_report(&declaration, &request.key_choice, &mut consents)?;
        Self::try_confirm_key_persistence(&declaration, &request.key_choice, encryption_creation)?;
        let mut walk = self.walk(
            &declaration,
            &request.key_choice,
            &consents,
            Phase::Creation,
        );
        let installation_result = self.try_install_steps(&mut walk, &declaration, request);
        walk.try_finish_installation(installation_result)?;
        Ok(walk.storage_report())
    }

    fn try_install_steps(
        &self,
        walk: &mut Walk<'_, C>,
        declaration: &Declaration,
        request: &InstallationRequest,
    ) -> Result<(), Error> {
        walk.try_release_layers()?;
        walk.try_walk_layers()?;
        walk.try_mount_file_systems()?;
        walk.try_settle_root_layers()?;
        let supply_line = match request.closure_source {
            ClosureSource::Store | ClosureSource::Socket { .. } => {
                self.try_supply_listed_paths(request)?
            }
            ClosureSource::Network { .. } => {
                self.closure_supply
                    .try_supply_paths(&[], INSTALLATION_ROOT)
                    .map_err(|error| storage_error("closure supply", &error))?;
                String::from("supplied the closure from the network")
            }
        };
        self.report_sink.record_line(&supply_line);
        match request.closure_source {
            ClosureSource::Store => self.try_write_installation(walk, declaration, request),
            ClosureSource::Socket { .. } | ClosureSource::Network { .. } => {
                self.mount_table
                    .try_join_store(INSTALLATION_ROOT)
                    .map_err(|error| storage_error("mount table", &error))?;
                let arrangement_result = self.try_write_installation(walk, declaration, request);
                let leaving_result = self
                    .mount_table
                    .try_leave_store()
                    .map_err(|error| storage_error("mount table", &error));
                arrangement_result?;
                leaving_result
            }
        }
    }

    fn try_supply_listed_paths(&self, request: &InstallationRequest) -> Result<String, Error> {
        let closure_directory = request.closure_directory.as_deref();
        let absent_paths = self
            .closure_store
            .try_read_absent_paths(&request.generation, closure_directory, INSTALLATION_ROOT)
            .map_err(|error| storage_error("closure store", &error))?;
        if !absent_paths.is_empty() {
            self.closure_supply
                .try_supply_paths(&absent_paths, INSTALLATION_ROOT)
                .map_err(|error| storage_error("closure supply", &error))?;
        }
        self.closure_store
            .try_register_closure(&request.generation, closure_directory, INSTALLATION_ROOT)
            .map_err(|error| storage_error("closure store", &error))?;
        Ok(format!("supplied {} paths", absent_paths.len()))
    }

    fn try_write_installation(
        &self,
        walk: &mut Walk<'_, C>,
        declaration: &Declaration,
        request: &InstallationRequest,
    ) -> Result<(), Error> {
        self.try_write_key(declaration, &request.key_choice)?;
        self.try_write_secrets(&request.secrets)?;
        self.try_write_copies(&request.generation, &request.copies)?;
        self.mount_table
            .try_bind_system_trees(INSTALLATION_ROOT)
            .map_err(|error| storage_error("mount table", &error))?;
        self.transition
            .try_hand_package_locations(INSTALLATION_ROOT)?;
        self.transition
            .try_write_rooted_hierarchy(&request.generation)?;
        self.report_sink
            .record_line("wrote the packages and the tree of every flavor below /usr/lib");
        self.transition.try_boot(&request.generation)?;
        walk.try_install_boot_code(INSTALLATION_ROOT)
    }

    fn try_migrate(&self, request: MigrationRequest) -> Result<StorageReport, Error> {
        let MigrationRequest {
            generation,
            key_choice,
            confirmation,
        } = request;
        let declaration = self.try_read_declaration(&generation)?;
        let consents: Vec<Serial> = Vec::new();
        let InspectionOutcome { storage_report, .. } =
            self.try_inspect(&declaration, &key_choice, &consents)?;
        match storage_report.verdict() {
            ReportVerdict::Contradiction => {
                let serials = storage_report
                    .contradicting_serials()
                    .iter()
                    .map(ToString::to_string)
                    .collect();
                return Err(Error::StorageContradiction { serials });
            }
            ReportVerdict::Lock => return Err(Error::StorageLock),
            ReportVerdict::Agreement | ReportVerdict::Change => return Ok(storage_report),
            ReportVerdict::Migration => {}
        }
        let consent = match confirmation {
            Confirmation::Given => Consent::Overwrite,
            Confirmation::Request => self
                .consent_source
                .try_request_confirmation(&storage_report)
                .map_err(|error| storage_error("consent source", &error))?,
        };
        if consent == Consent::Refusal {
            return Err(Error::StorageConfirmationAbsence);
        }
        let mut walk = self.walk(&declaration, &key_choice, &consents, Phase::Migration);
        let migration_result = walk.try_walk_layers();
        walk.try_finish(migration_result)?;
        Ok(walk.storage_report())
    }
}

impl<C: StorageComposition> SynchronousCommandHandler<InstallationRequest> for StorageService<C> {
    type Outcome = Result<StorageReport, Error>;

    fn dispatch_command(&self, request: InstallationRequest) -> Self::Outcome {
        self.try_install(&request)
    }
}

impl<C: StorageComposition> SynchronousCommandHandler<BootCodeRequest> for StorageService<C> {
    type Outcome = Result<(), Error>;

    fn dispatch_command(&self, request: BootCodeRequest) -> Self::Outcome {
        let presence = self.try_read_declaration_presence(&request.generation)?;
        if presence == DeclarationPresence::Absence {
            return Ok(());
        }
        let declaration = self.try_read_declaration(&request.generation)?;
        let key_choice = KeyChoice::default();
        let mut walk = self.walk(&declaration, &key_choice, &[], Phase::Migration);
        walk.try_find_boot_disks()?;
        walk.try_install_boot_code(RUNNING_ROOT)
    }
}

impl<C: StorageComposition> SynchronousCommandHandler<MigrationRequest> for StorageService<C> {
    type Outcome = Result<StorageReport, Error>;

    fn dispatch_command(&self, request: MigrationRequest) -> Self::Outcome {
        self.try_migrate(request)
    }
}

impl<C: StorageComposition> SynchronousCommandHandler<TableRequest> for StorageService<C> {
    type Outcome = Result<(), Error>;

    fn dispatch_command(&self, request: TableRequest) -> Self::Outcome {
        let TableRequest { description, disk } = request;
        let table = self
            .declaration_source
            .try_read_table(&description)
            .map_err(|error| storage_error("storage declaration", &error))?;
        let device = DevicePath::from(disk);
        let signature = self
            .content_reader
            .try_read_signature(&device)
            .map_err(|error| storage_error("content reader", &error))?;
        if signature.maybe_format().is_some() {
            return Err(Error::StorageOccupation {
                device: device.to_string(),
            });
        }
        if table.scheme().carrier() == Carrier::Disk {
            return Ok(());
        }
        let disk_value = self
            .partition_table
            .try_read_disk(&device)
            .map_err(|error| storage_error("partition table", &error))?;
        let inventory = Inventory::Absence;
        let blueprint = LayoutParts {
            table: &table,
            disk: disk_value,
            inventory: &inventory,
        };
        let layout = Layout::try_from(blueprint).map_err(|error| {
            let description = format!("{device}: {error}");
            Error::StorageDeclaration { description }
        })?;
        self.partition_table
            .try_write_layout(&device, &layout)
            .map_err(|error| storage_error("partition table", &error))
    }
}

impl<C: StorageComposition> SynchronousQueryHandler<InspectionRequest> for StorageService<C> {
    fn resolve_query(&self, request: InspectionRequest) -> Result<StorageReport, Error> {
        let InspectionRequest {
            generation,
            key_choice,
            consents,
        } = request;
        let declaration = self.try_read_declaration(&generation)?;
        let InspectionOutcome { storage_report, .. } =
            self.try_inspect(&declaration, &key_choice, &consents)?;
        Ok(storage_report)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::storage::declaration_factory::STORAGE_SERIAL;
    use crate::fixture::storage::declaration_factory::dataset_declaration_factory;
    use crate::fixture::storage::declaration_factory::declaration_factory;
    use crate::fixture::storage::declaration_factory::entire_disk_declaration_factory;
    use crate::fixture::storage::declaration_factory::entire_disk_table_factory;
    use crate::fixture::storage::declaration_factory::table_factory;
    use crate::fixture::storage::service_fixture::STORAGE_GENERATION;
    use crate::fixture::storage::service_fixture::ServiceFixture;
    use crate::fixture::storage::service_fixture::ServiceFixtureParts;
    use crate::fixture::storage::world::StorageWorld;
    use crate::storage::layer::finding::Finding;

    fn occupied_world(consent: Consent) -> StorageWorld {
        let mut world = StorageWorld {
            consent,
            ..StorageWorld::default()
        };
        world
            .signatures
            .insert(String::from("/dev/target"), String::from("ext4"));
        world
    }

    fn fixture_factory(world: StorageWorld) -> ServiceFixture {
        let parts = ServiceFixtureParts {
            declaration: declaration_factory(),
            table: Some(table_factory()),
            world,
        };
        ServiceFixture::from(parts)
    }

    fn inspection_request() -> InspectionRequest {
        InspectionRequest {
            generation: STORAGE_GENERATION.to_owned(),
            key_choice: KeyChoice::default(),
            consents: Vec::new(),
        }
    }

    fn installation_request() -> InstallationRequest {
        InstallationRequest {
            generation: STORAGE_GENERATION.to_owned(),
            key_choice: KeyChoice::default(),
            closure_directory: None,
            closure_source: ClosureSource::Store,
            declaration_directory: None,
            consents: Vec::new(),
            secrets: Vec::new(),
            copies: Vec::new(),
        }
    }

    #[test]
    fn an_installation_from_the_store_supplies_its_absent_paths_and_joins_no_store() {
        let fixture = fixture_factory(StorageWorld::default());

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        assert_eq!(
            fixture.journal.borrow().stores,
            vec![
                String::from("supplied /nix/store/a-absent into /mnt"),
                String::from("closure registered in /mnt"),
            ]
        );
    }

    #[test]
    fn an_installation_from_a_socket_supplies_the_mounted_root_and_joins_its_store_until_it_is_written()
     {
        let fixture = fixture_factory(StorageWorld::default());
        let request = InstallationRequest {
            closure_source: ClosureSource::Socket {
                path: String::from("/run/closure.socket"),
            },
            ..installation_request()
        };

        let outcome = fixture.service.dispatch_command(request);

        assert!(outcome.is_ok(), "{outcome:?}");
        assert_eq!(
            fixture.journal.borrow().stores,
            vec![
                String::from("supplied /nix/store/a-absent into /mnt"),
                String::from("closure registered in /mnt"),
                String::from("store joined with /mnt"),
                String::from("store left"),
            ]
        );
    }

    #[test]
    fn an_installation_from_the_network_realises_the_paths_whose_registration_comes_with_them() {
        let fixture = fixture_factory(StorageWorld::default());
        let request = InstallationRequest {
            closure_source: ClosureSource::Network {
                derivation: String::from("/nix/store/a-generation.drv"),
            },
            ..installation_request()
        };

        let outcome = fixture.service.dispatch_command(request);

        assert!(outcome.is_ok(), "{outcome:?}");
        assert_eq!(
            fixture.journal.borrow().stores,
            vec![
                String::from("supplied what /mnt lacks"),
                String::from("store joined with /mnt"),
                String::from("store left"),
            ]
        );
    }

    #[test]
    fn the_inspection_of_a_blank_disk_reports_every_layer_missing_and_changes_nothing() {
        let fixture = fixture_factory(StorageWorld::default());

        let storage_report = fixture.service.resolve_query(inspection_request());

        let verdict = storage_report.map(|storage_report| storage_report.verdict());
        assert_eq!(verdict, Ok(ReportVerdict::Change));
        let journal = fixture.journal.borrow();
        assert_eq!(
            journal.entries,
            vec![
                String::from("missing pool system disk target"),
                String::from("missing file system system.root"),
            ]
        );
        assert_eq!(journal.runs, Vec::<String>::new());
        assert_eq!(journal.layouts, Vec::<String>::new());
        assert_eq!(journal.erasures, Vec::<String>::new());
    }

    #[test]
    fn a_disk_with_another_signature_contradicts_and_the_inspection_touches_nothing() {
        let fixture = fixture_factory(occupied_world(Consent::Refusal));

        let storage_report = fixture.service.resolve_query(inspection_request());

        let verdict = storage_report.map(|storage_report| storage_report.verdict());
        assert_eq!(verdict, Ok(ReportVerdict::Contradiction));
        let journal = fixture.journal.borrow();
        assert_eq!(journal.runs, Vec::<String>::new());
        assert_eq!(journal.layouts, Vec::<String>::new());
        assert_eq!(journal.erasures, Vec::<String>::new());
    }

    #[test]
    fn an_installation_without_consent_refuses_a_contradicting_disk_before_any_change() {
        let fixture = fixture_factory(occupied_world(Consent::Refusal));

        let outcome = fixture.service.dispatch_command(installation_request());

        let refusal = Error::StorageContradiction {
            serials: vec![String::from(STORAGE_SERIAL)],
        };
        assert_eq!(outcome, Err(refusal));
        let journal = fixture.journal.borrow();
        assert_eq!(journal.losses, vec![String::from(STORAGE_SERIAL); 2]);
        assert_eq!(journal.runs, Vec::<String>::new());
        assert_eq!(journal.layouts, Vec::<String>::new());
        assert_eq!(journal.erasures, Vec::<String>::new());
    }

    #[test]
    fn an_installation_writes_every_secret_below_the_root_of_the_installation() {
        let fixture = fixture_factory(occupied_world(Consent::Overwrite));
        let secret = SecretCopy {
            source: String::from("/run/keys.txt"),
            target: String::from("/persist/age/keys.txt"),
        };
        let request = InstallationRequest {
            secrets: vec![secret],
            ..installation_request()
        };

        let outcome = fixture.service.dispatch_command(request);

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert!(
            journal
                .lines
                .contains(&String::from("secret written at /persist/age/keys.txt"))
        );
    }

    #[test]
    fn an_installation_with_consent_erases_the_disk_and_creates_every_layer() {
        let fixture = fixture_factory(occupied_world(Consent::Overwrite));

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert_eq!(
            journal.erasures,
            vec![String::from("/dev/target"), String::from("/dev/target1")]
        );
        assert_eq!(journal.layouts, vec![String::from("/dev/target 1")]);
        assert!(
            journal
                .runs
                .contains(&String::from("ext4-creation /dev/target1"))
        );
        assert!(
            journal
                .entries
                .contains(&String::from("overwritten pool system disk target"))
        );
    }

    #[test]
    fn a_volume_with_tools_of_its_own_is_created_by_them_and_not_by_a_device() {
        let parts = ServiceFixtureParts {
            declaration: dataset_declaration_factory(),
            table: Some(table_factory()),
            world: StorageWorld::default(),
        };
        let fixture = ServiceFixture::from(parts);

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        let runs: Vec<&str> = journal.runs.iter().map(String::as_str).collect();
        let creations: Vec<&str> = runs
            .iter()
            .copied()
            .filter(|run| run.contains("-creation"))
            .collect();
        assert_eq!(
            creations,
            vec![
                "pool-creation /dev/target1",
                "dataset-creation vault/root",
                "zfs-creation vault/root",
            ]
        );
        assert!(
            journal
                .entries
                .contains(&String::from("created volume system.root.root")),
            "{:?}",
            journal.entries
        );
    }

    #[test]
    fn a_blank_disk_is_installed_without_any_erasure() {
        let fixture = fixture_factory(StorageWorld::default());

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert_eq!(journal.erasures, Vec::<String>::new());
        assert_eq!(journal.layouts, vec![String::from("/dev/target 1")]);
        assert_eq!(
            journal.runs,
            vec![
                String::from("ext4-creation /dev/target1"),
                String::from("ext4-mount /dev/target1 /mnt /"),
            ]
        );
    }

    #[test]
    fn a_migration_of_storage_that_waits_for_none_changes_nothing() {
        let fixture = fixture_factory(StorageWorld::default());
        let request = MigrationRequest {
            generation: STORAGE_GENERATION.to_owned(),
            key_choice: KeyChoice::default(),
            confirmation: Confirmation::Given,
        };

        let outcome = fixture.service.dispatch_command(request);

        let verdict = outcome.map(|storage_report| storage_report.verdict());
        assert_eq!(verdict, Ok(ReportVerdict::Change));
        assert_eq!(fixture.journal.borrow().runs, Vec::<String>::new());
    }

    #[test]
    fn the_table_of_an_empty_image_is_written() {
        let fixture = fixture_factory(StorageWorld::default());
        let request = TableRequest {
            description: String::from("table.json"),
            disk: String::from("disk.raw"),
        };

        let outcome = fixture.service.dispatch_command(request);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            fixture.journal.borrow().layouts,
            vec![String::from("disk.raw 1")]
        );
    }

    #[test]
    fn an_empty_image_of_an_entire_disk_gains_no_table() {
        let parts = ServiceFixtureParts {
            declaration: entire_disk_declaration_factory(),
            table: Some(entire_disk_table_factory()),
            world: StorageWorld::default(),
        };
        let fixture = ServiceFixture::from(parts);
        let request = TableRequest {
            description: String::from("table.json"),
            disk: String::from("disk.raw"),
        };

        let outcome = fixture.service.dispatch_command(request);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fixture.journal.borrow().layouts, Vec::<String>::new());
    }

    #[test]
    fn an_occupied_image_of_an_entire_disk_is_refused() {
        let mut world = StorageWorld::default();
        world
            .signatures
            .insert(String::from("disk.raw"), String::from("gpt"));
        let parts = ServiceFixtureParts {
            declaration: entire_disk_declaration_factory(),
            table: Some(entire_disk_table_factory()),
            world,
        };
        let fixture = ServiceFixture::from(parts);
        let request = TableRequest {
            description: String::from("table.json"),
            disk: String::from("disk.raw"),
        };

        let outcome = fixture.service.dispatch_command(request);

        let refusal = Error::StorageOccupation {
            device: String::from("disk.raw"),
        };
        assert_eq!(outcome, Err(refusal));
    }

    #[test]
    fn an_installation_onto_an_entire_disk_writes_no_table_and_creates_its_layer_on_the_disk() {
        let parts = ServiceFixtureParts {
            declaration: entire_disk_declaration_factory(),
            table: None,
            world: StorageWorld::default(),
        };
        let fixture = ServiceFixture::from(parts);

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert_eq!(journal.layouts, Vec::<String>::new());
        assert_eq!(
            journal.runs,
            vec![
                String::from("ext4-creation /dev/target"),
                String::from("ext4-mount /dev/target /mnt /"),
            ]
        );
    }

    #[test]
    fn an_entire_disk_with_another_signature_contradicts_at_its_layer_and_is_erased_with_consent() {
        let mut world = occupied_world(Consent::Overwrite);
        world
            .findings
            .insert(String::from("ext4-probe"), Finding::Contradiction);
        let parts = ServiceFixtureParts {
            declaration: entire_disk_declaration_factory(),
            table: None,
            world,
        };
        let fixture = ServiceFixture::from(parts);

        let outcome = fixture.service.dispatch_command(installation_request());

        assert!(outcome.is_ok(), "{outcome:?}");
        let journal = fixture.journal.borrow();
        assert_eq!(journal.losses, vec![String::from(STORAGE_SERIAL); 2]);
        assert_eq!(journal.erasures, vec![String::from("/dev/target")]);
        assert_eq!(journal.layouts, Vec::<String>::new());
    }

    #[test]
    fn the_table_of_an_occupied_image_is_refused() {
        let mut world = StorageWorld::default();
        world
            .signatures
            .insert(String::from("disk.raw"), String::from("gpt"));
        let fixture = fixture_factory(world);
        let request = TableRequest {
            description: String::from("table.json"),
            disk: String::from("disk.raw"),
        };

        let outcome = fixture.service.dispatch_command(request);

        let refusal = Error::StorageOccupation {
            device: String::from("disk.raw"),
        };
        assert_eq!(outcome, Err(refusal));
        assert_eq!(fixture.journal.borrow().layouts, Vec::<String>::new());
    }
}
