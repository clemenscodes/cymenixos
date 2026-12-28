use std::cell::RefCell;
use std::rc::Rc;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;

use crate::fixture::error::FixtureError;
use crate::fixture::storage::journal::StorageJournal;
use crate::fixture::storage::world::StorageWorld;
use crate::port::storage::closure_store::ClosureStore;
use crate::port::storage::closure_supply::ClosureSupply;
use crate::port::storage::consent_source::ConsentSource;
use crate::port::storage::content_reader::ContentReader;
use crate::port::storage::declaration_source::DeclarationSource;
use crate::port::storage::disk_finder::DiskFinder;
use crate::port::storage::disk_finder::search_outcome::SearchOutcome;
use crate::port::storage::key_store::KeyStore;
use crate::port::storage::layer_tool::LayerTool;
use crate::port::storage::mount_table::MountTable;
use crate::port::storage::partition_table::PartitionTable;
use crate::port::storage::report_sink::ReportSink;
use crate::port::storage::signature_eraser::SignatureEraser;
use crate::port::storage::tree_copy::CopyOwnership;
use crate::port::storage::tree_copy::TreeCopy;
use crate::storage::arrangement::layout::Layout;
use crate::storage::declaration::Declaration;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::disk_declaration::DiskDeclaration;
use crate::storage::declaration::partition_index::PartitionIndex;
use crate::storage::declaration::tool::Tool;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::device_presence::DevicePresence;
use crate::storage::disk::Disk;
use crate::storage::disk::extent::Extent;
use crate::storage::disk::extent::parts::ExtentParts;
use crate::storage::disk::parts::DiskParts;
use crate::storage::disk::sector_size::SectorSize;
use crate::storage::inventory::Inventory;
use crate::storage::key_presence::KeyPresence;
use crate::storage::layer::consent::Consent;
use crate::storage::layer::finding::Finding;
use crate::storage::loss::Loss;
use crate::storage::loss::content::Content;
use crate::storage::loss::format::Format;
use crate::storage::loss::signature::Signature;
use crate::storage::mount_presence::MountPresence;
use crate::storage::report::report_entry::ReportEntry;
use crate::storage::report::storage_report::StorageReport;
use crate::storage::size::quantity::Quantity;
use crate::storage::table::Table;

const GIBIBYTE: u64 = 1024 * 1024 * 1024;

pub struct StorageFake {
    declaration: Declaration,
    table: Option<Table>,
    world: Rc<StorageWorld>,
    journal: Rc<RefCell<StorageJournal>>,
}

pub struct StorageFakeParts {
    pub declaration: Declaration,
    pub table: Option<Table>,
    pub world: Rc<StorageWorld>,
    pub journal: Rc<RefCell<StorageJournal>>,
}

impl StorageFake {
    pub fn journal_lines(&self) -> Vec<String> {
        self.journal.borrow().lines.clone()
    }
}

impl From<StorageFakeParts> for StorageFake {
    fn from(parts: StorageFakeParts) -> Self {
        let StorageFakeParts {
            declaration,
            table,
            world,
            journal,
        } = parts;
        Self {
            declaration,
            table,
            world,
            journal,
        }
    }
}

impl Layer for StorageFake {
    type Layer = InfrastructureLayer;
}

impl Adapter for StorageFake {}

impl Port for StorageFake {}

impl DrivenPort for StorageFake {}

impl StorageFake {
    fn note_run(&self, tool: &Tool, arguments: &[String]) {
        let run = format!("{tool} {}", arguments.join(" "));
        self.journal.borrow_mut().runs.push(run);
    }
}

impl DeclarationSource for StorageFake {
    type Error = FixtureError;

    fn try_read_declaration_presence(&self, _: &str) -> Result<DeclarationPresence, Self::Error> {
        Ok(DeclarationPresence::Presence)
    }

    fn try_read_declaration(&self, _: &str) -> Result<Declaration, Self::Error> {
        Ok(self.declaration.clone())
    }

    fn try_read_table(&self, path: &str) -> Result<Table, Self::Error> {
        self.table
            .clone()
            .ok_or_else(|| FixtureError::from(format!("{path} has no table")))
    }
}

impl DiskFinder for StorageFake {
    type Error = FixtureError;

    fn try_find_disk(&self, disk: &DiskDeclaration) -> Result<SearchOutcome, Self::Error> {
        let path = format!("/dev/{}", disk.role());
        Ok(SearchOutcome::Device(DevicePath::from(path)))
    }

    fn try_read_partition_presence(
        &self,
        _: &DevicePath,
        _: PartitionIndex,
    ) -> Result<DevicePresence, Self::Error> {
        Ok(DevicePresence::Presence)
    }

    fn try_find_partition(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<SearchOutcome, Self::Error> {
        let path = format!("{disk}{index}");
        Ok(SearchOutcome::Device(DevicePath::from(path)))
    }

    fn try_read_device_presence(&self, _: &DevicePath) -> Result<DevicePresence, Self::Error> {
        Ok(DevicePresence::Presence)
    }

    fn try_read_sector_count(&self, _: &DevicePath) -> Result<u64, Self::Error> {
        Ok(2048)
    }
}

impl PartitionTable for StorageFake {
    type Error = FixtureError;

    fn try_read_disk(&self, _: &DevicePath) -> Result<Disk, Self::Error> {
        let sector_size =
            SectorSize::try_from(512).map_err(|error| FixtureError::from(error.to_string()))?;
        let parts = DiskParts {
            capacity: Quantity::from(4 * GIBIBYTE),
            sector_size,
        };
        Ok(Disk::from(parts))
    }

    fn try_read_inventory(&self, _: &DevicePath) -> Result<Inventory, Self::Error> {
        Ok(Inventory::Absence)
    }

    fn try_write_layout(&self, disk: &DevicePath, layout: &Layout) -> Result<(), Self::Error> {
        let record = format!("{disk} {}", layout.arrangements().len());
        self.journal.borrow_mut().layouts.push(record);
        Ok(())
    }

    fn try_read_extent(&self, _: &DevicePath, _: PartitionIndex) -> Result<Extent, Self::Error> {
        let parts = ExtentParts {
            start: 2048,
            sector_count: 2048,
        };
        Ok(Extent::from(parts))
    }
}

impl ContentReader for StorageFake {
    type Error = FixtureError;

    fn try_read_signature(&self, device: &DevicePath) -> Result<Signature, Self::Error> {
        let signature = match self.world.signatures.get(device.text()) {
            Some(format) => Signature::Presence {
                format: Format::from(format.as_str()),
            },
            None => Signature::Absence,
        };
        Ok(signature)
    }

    fn try_read_contents(&self, _: &DevicePath) -> Result<Vec<Content>, Self::Error> {
        Ok(Vec::new())
    }
}

impl SignatureEraser for StorageFake {
    type Error = FixtureError;

    fn try_erase_signatures(&self, device: &DevicePath) -> Result<(), Self::Error> {
        self.journal.borrow_mut().erasures.push(device.to_string());
        Ok(())
    }
}

impl LayerTool for StorageFake {
    type Error = FixtureError;

    fn try_probe_layer(&self, tool: &Tool, _: &[String]) -> Result<Finding, Self::Error> {
        Ok(self
            .world
            .findings
            .get(tool.text())
            .copied()
            .unwrap_or(Finding::Absence))
    }

    fn try_run_tool(&self, tool: &Tool, arguments: &[String]) -> Result<(), Self::Error> {
        self.note_run(tool, arguments);
        Ok(())
    }
}

impl ConsentSource for StorageFake {
    type Error = FixtureError;

    fn try_request_consent(&self, loss: &Loss) -> Result<Consent, Self::Error> {
        self.journal
            .borrow_mut()
            .losses
            .push(loss.serial().to_string());
        Ok(self.world.consent)
    }

    fn try_request_confirmation(&self, _: &StorageReport) -> Result<Consent, Self::Error> {
        Ok(self.world.consent)
    }
}

impl KeyStore for StorageFake {
    type Error = FixtureError;

    fn try_read_key(&self) -> Result<KeyPresence, Self::Error> {
        Ok(KeyPresence::Absence)
    }

    fn try_create_key(&self) -> Result<String, Self::Error> {
        Ok(String::from("/run/cymenixos/storage/unlocking.key"))
    }
}

impl ClosureStore for StorageFake {
    type Error = FixtureError;

    fn try_read_absent_paths(
        &self,
        _: &str,
        _: Option<&str>,
        _: &str,
    ) -> Result<Vec<String>, Self::Error> {
        Ok(vec![String::from("/nix/store/a-absent")])
    }

    fn try_register_closure(
        &self,
        _: &str,
        _: Option<&str>,
        root: &str,
    ) -> Result<(), Self::Error> {
        let store = format!("closure registered in {root}");
        self.journal.borrow_mut().stores.push(store);
        Ok(())
    }
}

impl ClosureSupply for StorageFake {
    type Error = FixtureError;

    fn try_supply_paths(&self, paths: &[String], root: &str) -> Result<(), Self::Error> {
        let store = if paths.is_empty() {
            format!("supplied what {root} lacks")
        } else {
            format!("supplied {} into {root}", paths.join(" "))
        };
        self.journal.borrow_mut().stores.push(store);
        Ok(())
    }
}

impl MountTable for StorageFake {
    type Error = FixtureError;

    fn try_read_mount_presence(&self, path: &str) -> Result<MountPresence, Self::Error> {
        let presence = if self.world.mounts.iter().any(|mount| mount == path) {
            MountPresence::Presence
        } else {
            MountPresence::Absence
        };
        Ok(presence)
    }

    fn try_mount_system_partition(&self, _: &DevicePath, _: &str) -> Result<(), Self::Error> {
        Ok(())
    }

    fn try_unmount(&self, _: &str) -> Result<(), Self::Error> {
        Ok(())
    }

    fn try_unmount_tree(&self, path: &str) -> Result<(), Self::Error> {
        let run = format!("unmount {path}");
        self.journal.borrow_mut().runs.push(run);
        Ok(())
    }

    fn try_bind_system_trees(&self, _: &str) -> Result<(), Self::Error> {
        Ok(())
    }

    fn try_join_store(&self, root: &str) -> Result<(), Self::Error> {
        let store = format!("store joined with {root}");
        self.journal.borrow_mut().stores.push(store);
        Ok(())
    }

    fn try_leave_store(&self) -> Result<(), Self::Error> {
        self.journal
            .borrow_mut()
            .stores
            .push(String::from("store left"));
        Ok(())
    }
}

impl TreeCopy for StorageFake {
    type Error = FixtureError;

    fn try_write_tree(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let tree = format!("{source} into {target}");
        self.journal.borrow_mut().trees.push(tree);
        Ok(())
    }

    fn try_write_secret(&self, _: &str, _: &str) -> Result<(), Self::Error> {
        Ok(())
    }

    fn try_copy_tree(&self, _: &str, _: &str, _: &CopyOwnership) -> Result<(), Self::Error> {
        Ok(())
    }
}

impl ReportSink for StorageFake {
    fn record_entry(&self, entry: &ReportEntry) {
        self.journal.borrow_mut().entries.push(entry.to_string());
    }

    fn record_loss(&self, loss: &Loss) {
        self.journal
            .borrow_mut()
            .losses
            .push(loss.serial().to_string());
    }

    fn record_line(&self, text: &str) {
        self.journal.borrow_mut().lines.push(text.to_owned());
    }
}
