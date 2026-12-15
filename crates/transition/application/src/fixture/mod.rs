pub mod account_database;
pub mod activity_log;
pub mod card_reader;
pub mod composition;
pub mod error;
pub mod file_system;
pub mod generation_comparison;
pub mod hash_function;
pub mod package_store;
pub mod privilege_elevation;
pub mod profile_store;
pub mod program_runner;
pub mod record_reader;
pub mod remote_host;
pub mod secret;
pub mod source;
pub mod state_store;
pub mod storage;
pub mod volume_growth;
pub mod wake_sender;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::entry::parts::EntryParts;
use transition_core_entry::mode::Mode;
use transition_core_generation::cost::Cost;
use transition_core_generation::manifest::Manifest;
use transition_core_generation::manifest::parts::ManifestParts;
use transition_core_generation::manifest_entry::ManifestEntry;
use transition_core_generation::manifest_entry::parts::ManifestEntryParts;

use crate::boot::record::BootRecord;
use crate::boot::record::files::Files;
use crate::boot::record::files::parts::FilesParts;
use crate::boot::record::menu::Menu;
use crate::boot::record::menu::parts::MenuParts;
use crate::boot::record::parts::BootRecordParts;
use crate::flavor::record::parts::FlavorRecordParts;
use crate::machine_root::MachineRoot;
use crate::transition::Transition;
use crate::transition::parts::TransitionParts;
use account_database::AccountDatabaseFixture;
use activity_log::ActivityLogFixture;
use composition::CompositionFixture;
use file_system::FileSystemFixture;
use hash_function::HashFunctionFixture;
use package_store::PackageStoreFixture;
use profile_store::ProfileStoreFixture;
use program_runner::ProgramRunnerFixture;
use record_reader::RecordReaderFixture;
use state_store::StateStoreFixture;
use volume_growth::VolumeGrowthFixture;

const MACHINE_GENERATIONS: [&str; 2] = ["/nix/store/a-generation", "/nix/store/b-generation"];

pub fn link_factory(path: &str, target: &str) -> Entry {
    Entry::from(EntryParts {
        path: path.to_owned(),
        content: Content::Link {
            target: target.to_owned(),
        },
    })
}

pub fn file_factory(path: &str, source: &str) -> Entry {
    Entry::from(EntryParts {
        path: path.to_owned(),
        content: Content::File {
            source: source.to_owned(),
            mode: Mode::from(0o644),
            capabilities: None,
        },
    })
}

pub fn directory_factory(path: &str) -> Entry {
    Entry::from(EntryParts {
        path: path.to_owned(),
        content: Content::Directory {
            mode: Mode::from(0o700),
        },
    })
}

pub fn mirror_factory(path: &str, source: &str) -> Entry {
    Entry::from(EntryParts {
        path: path.to_owned(),
        content: Content::Mirror {
            source: source.to_owned(),
        },
    })
}

pub fn manifest_factory(kernel_digest: &str) -> Manifest {
    let parts = ManifestEntryParts {
        instance_path: "flavors.console.startup.kernel".to_owned(),
        adapter_name: "linux".to_owned(),
        digest: kernel_digest.to_owned(),
        adapter_cost: Cost::Reboot,
        setting_costs: vec![Cost::Reboot],
    };
    let entry = ManifestEntry::from(parts);
    let entries = vec![entry];
    let parts = ManifestParts {
        entries,
        grants: Vec::new(),
        homes: Vec::new(),
    };
    Manifest::from(parts)
}

pub fn boot_record_factory(generation: &str) -> BootRecord {
    let menu_parts = MenuParts {
        path: "/boot/grub/grub.cfg".to_owned(),
        header: "set timeout=1\n".to_owned(),
        entry_template: "entry @title@ @kernel@ @parameters@\n".to_owned(),
        firmware: None,
        group_template: None,
        selection_template: None,
        environment: None,
    };
    let files_parts = FilesParts {
        directory: "/boot/cymenixos".to_owned(),
        mount_point: "/".to_owned(),
        retention: None,
        growths: Vec::new(),
    };
    let parts = BootRecordParts {
        kernel: format!("{generation}/kernel"),
        initramfs: format!("{generation}/initramfs"),
        parameters: Vec::new(),
        menu: Menu::from(menu_parts),
        files: Files::from(files_parts),
        firmware_selection: None,
        card_signature: false,
    };
    BootRecord::from(parts)
}

pub fn flavor_record_parts_factory(default_flavor: &str, flavors: &[&str]) -> FlavorRecordParts {
    FlavorRecordParts {
        default_flavor: default_flavor.to_owned(),
        flavors: flavors.iter().copied().map(str::to_owned).collect(),
    }
}

pub fn records_factory(generation: &str, kernel_digest: &str) -> RecordReaderFixture {
    let mut records = RecordReaderFixture::default();
    records.insert_generation(generation, kernel_digest);
    records
}

fn file_system_factory() -> FileSystemFixture {
    let file_system = FileSystemFixture::default();
    for machine_generation in MACHINE_GENERATIONS {
        let generations = [
            machine_generation.to_owned(),
            format!("{machine_generation}/flavors/desktop"),
            format!("{machine_generation}/flavors/gaming"),
        ];
        for generation in generations {
            let program_directory = format!("{generation}/bin");
            file_system.insert_entry_names(&program_directory, &["env", "sh"]);
        }
    }
    file_system.insert_text("/persist/password", "$y$hash\n");
    file_system
}

pub fn transition_factory(records: RecordReaderFixture) -> Transition<CompositionFixture> {
    let root = MachineRoot::Running;
    rooted_transition_factory(records, root)
}

pub fn rooted_transition_factory(
    records: RecordReaderFixture,
    root: MachineRoot,
) -> Transition<CompositionFixture> {
    let file_system = file_system_factory();
    let parts = TransitionParts {
        file_system,
        record_reader: records,
        state_store: StateStoreFixture::default(),
        account_database: AccountDatabaseFixture::default(),
        profile_store: ProfileStoreFixture::default(),
        program_runner: ProgramRunnerFixture::default(),
        volume_growth: VolumeGrowthFixture::default(),
        package_store: PackageStoreFixture::default(),
        hash_function: HashFunctionFixture,
        activity_log: ActivityLogFixture::default(),
        root,
    };
    Transition::from(parts)
}

pub fn boot_files_record_factory(
    generation: &str,
    retention: Option<usize>,
    growths: &[&str],
) -> BootRecord {
    let record = boot_record_factory(generation);
    let files_parts = FilesParts {
        directory: "/boot/cymenixos".to_owned(),
        mount_point: "/".to_owned(),
        retention,
        growths: growths.iter().copied().map(str::to_owned).collect(),
    };
    let parts = BootRecordParts {
        kernel: record.kernel().to_owned(),
        initramfs: record.initramfs().to_owned(),
        parameters: record.parameters().to_vec(),
        menu: record.menu().clone(),
        files: Files::from(files_parts),
        firmware_selection: record.maybe_firmware_selection().map(ToOwned::to_owned),
        card_signature: false,
    };
    BootRecord::from(parts)
}

pub fn firmware_record_factory(generation: &str, selection: &str) -> BootRecord {
    let record = boot_record_factory(generation);
    let parts = BootRecordParts {
        kernel: record.kernel().to_owned(),
        initramfs: record.initramfs().to_owned(),
        parameters: record.parameters().to_vec(),
        menu: record.menu().clone(),
        files: record.files().clone(),
        firmware_selection: Some(selection.to_owned()),
        card_signature: false,
    };
    BootRecord::from(parts)
}
