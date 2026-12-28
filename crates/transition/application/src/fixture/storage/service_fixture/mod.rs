use std::cell::RefCell;
use std::rc::Rc;

use crate::fixture::clock::ClockFixture;
use crate::fixture::composition::CompositionFixture;
use crate::fixture::record_reader::RecordReaderFixture;
use crate::fixture::rooted_transition_factory;
use crate::fixture::storage::journal::StorageJournal;
use crate::fixture::storage::storage_fake::StorageFake;
use crate::fixture::storage::storage_fake::StorageFakeParts;
use crate::fixture::storage::world::StorageWorld;
use crate::machine_root::MachineRoot;
use crate::storage::declaration::Declaration;
use crate::storage::storage_service::StorageService;
use crate::storage::storage_service::parts::StorageServiceParts;
use crate::storage::table::Table;

pub const STORAGE_GENERATION: &str = "/nix/store/a-generation";

pub struct ServiceFixture {
    pub service: StorageService<CompositionFixture>,
    pub journal: Rc<RefCell<StorageJournal>>,
}

pub struct ServiceFixtureParts {
    pub declaration: Declaration,
    pub table: Option<Table>,
    pub world: StorageWorld,
}

impl From<ServiceFixtureParts> for ServiceFixture {
    fn from(parts: ServiceFixtureParts) -> Self {
        let ServiceFixtureParts {
            declaration,
            table,
            world,
        } = parts;
        let journal = Rc::new(RefCell::new(StorageJournal::default()));
        let shared_world = Rc::new(world);
        let fake = || {
            StorageFake::from(StorageFakeParts {
                declaration: declaration.clone(),
                table: table.clone(),
                world: Rc::clone(&shared_world),
                journal: Rc::clone(&journal),
            })
        };
        let mut records = RecordReaderFixture::default();
        records.insert_machine_generation(STORAGE_GENERATION, "a");
        let root = MachineRoot::Directory {
            path: String::from("/mnt"),
        };
        let transition = rooted_transition_factory(records, root);
        let service_parts = StorageServiceParts {
            declaration_source: fake(),
            disk_finder: fake(),
            partition_table: fake(),
            content_reader: fake(),
            signature_eraser: fake(),
            layer_tool: fake(),
            consent_source: fake(),
            key_store: fake(),
            closure_store: fake(),
            closure_supply: fake(),
            mount_table: fake(),
            tree_copy: fake(),
            report_sink: fake(),
            transition,
            clock: ClockFixture::default(),
        };
        let service = StorageService::from(service_parts);
        Self { service, journal }
    }
}
