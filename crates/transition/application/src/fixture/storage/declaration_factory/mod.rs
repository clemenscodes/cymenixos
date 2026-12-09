use transition_core_storage_declaration::boot_code::BootCode;
use transition_core_storage_declaration::boot_code::parts::BootCodeParts;
use transition_core_storage_declaration::declaration::Declaration;
use transition_core_storage_declaration::declaration::parts::DeclarationParts;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::disk_declaration::DiskDeclaration;
use transition_core_storage_declaration::disk_declaration::parts::DiskDeclarationParts;
use transition_core_storage_declaration::enrollment::Enrollment;
use transition_core_storage_declaration::file_system::FileSystem;
use transition_core_storage_declaration::file_system::parts::FileSystemParts;
use transition_core_storage_declaration::layer_name::LayerName;
use transition_core_storage_declaration::mount_point::MountPoint;
use transition_core_storage_declaration::overhead::Overhead;
use transition_core_storage_declaration::partition_layer::PartitionLayer;
use transition_core_storage_declaration::partition_layer::parts::PartitionLayerParts;
use transition_core_storage_declaration::partition_number::PartitionNumber;
use transition_core_storage_declaration::pool::Pool;
use transition_core_storage_declaration::pool::parts::PoolParts;
use transition_core_storage_declaration::pool_name::PoolName;
use transition_core_storage_declaration::replication::Replication;
use transition_core_storage_declaration::role::Role;
use transition_core_storage_declaration::role_table::RoleTable;
use transition_core_storage_declaration::role_table::parts::RoleTableParts;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_declaration::subpool::Subpool;
use transition_core_storage_declaration::subpool::parts::SubpoolParts;
use transition_core_storage_declaration::tool::Tool;
use transition_core_storage_declaration::tools::Tools;
use transition_core_storage_declaration::tools::parts::ToolsParts;
use transition_core_storage_declaration::unlocking::Unlocking;
use transition_core_storage_declaration::unlocking::parts::UnlockingParts;
use transition_core_storage_declaration::volume::Volume;
use transition_core_storage_declaration::volume::parts::VolumeParts;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::kind::Kind;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::partition::Partition;
use transition_core_storage_partition::partition::parts::PartitionParts;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_size::share::Share;
use transition_core_storage_size::size::Size;
use transition_core_storage_table::designation::Designation;
use transition_core_storage_table::reference::Reference;
use transition_core_storage_table::scheme::Scheme;
use transition_core_storage_table::scheme::identity::Identity;
use transition_core_storage_table::scheme::limit::Limit;
use transition_core_storage_table::scheme::parts::SchemeParts;
use transition_core_storage_table::scheme::reserve::Reserve;
use transition_core_storage_table::scheme::slots::Slots;
use transition_core_storage_table::scheme::type_codes::TypeCodes;
use transition_core_storage_table::scheme::type_codes::parts::TypeCodesParts;
use transition_core_storage_table::table::Table;
use transition_core_storage_table::table::parts::TableParts;
use transition_core_storage_table::type_code::TypeCode;

pub const STORAGE_SERIAL: &str = "S6B0NL0W000001";

fn tool(name: &str) -> Tool {
    Tool::from(name)
}

pub fn table_factory() -> Table {
    let type_codes_parts = TypeCodesParts {
        data: TypeCode::from("data-code"),
        efi_system: TypeCode::from("efi-code"),
        bios_boot: Some(TypeCode::from("boot-code")),
    };
    let scheme_parts = SchemeParts {
        designation: Designation::from("gpt"),
        identity: Identity::Stored,
        reserve: Reserve::Trailer {
            header_sector_count: 1,
            entry_byte_count: 16384,
        },
        slots: Slots::Unbounded,
        limit: Limit::Unbounded,
        type_codes: TypeCodes::from(type_codes_parts),
    };
    let partition_parts = PartitionParts {
        name: Name::from("root"),
        identifier: Identifier::from("root-identifier"),
        kind: Kind::Data,
        preservation: Preservation::Creation {
            size: Size::Share {
                share: Share::Whole,
            },
        },
    };
    let parts = TableParts {
        scheme: Scheme::from(scheme_parts),
        identifier: Identifier::from("table-identifier"),
        reference: Reference::Identifier,
        partitions: vec![Partition::from(partition_parts)],
    };
    Table::from(parts)
}

fn tools_factory(prefix: &str, stated_tools: &[&str]) -> Tools {
    let named = |name: &str| {
        stated_tools
            .contains(&name)
            .then(|| tool(&format!("{prefix}-{name}")))
    };
    Tools::from(ToolsParts {
        probe: named("probe"),
        creation: named("creation"),
        growth: named("growth"),
        migration: None,
        shrinkage: None,
        mount: named("mount"),
        opening: named("opening"),
        closing: named("closing"),
    })
}

pub fn dataset_declaration_factory() -> Declaration {
    let file_system_parts = FileSystemParts {
        tools: tools_factory("zfs", &["probe", "creation", "mount"]),
        mount_points: vec![MountPoint::from("/")],
        replication: Replication::First,
    };
    let volume_parts = VolumeParts {
        name: LayerName::from("root"),
        device: DevicePath::from("vault/root"),
        tools: tools_factory("dataset", &["probe", "creation"]),
        file_system: Some(FileSystem::from(file_system_parts)),
    };
    let subpool_parts = SubpoolParts {
        tools: tools_factory("pool", &["probe", "creation", "opening", "closing"]),
        volumes: vec![Volume::from(volume_parts)],
    };
    let partition_parts = PartitionLayerParts {
        name: LayerName::from("root"),
        number: PartitionNumber::from(1),
        openings: Vec::new(),
        subpool: Some(Subpool::from(subpool_parts)),
        file_system: None,
        shrinkage: None,
    };
    partition_declaration_factory(PartitionLayer::from(partition_parts), None)
}

pub fn declaration_factory() -> Declaration {
    partition_declaration_factory(root_partition_layer(), None)
}

fn root_partition_layer() -> PartitionLayer {
    let tools_parts = ToolsParts {
        probe: Some(tool("ext4-probe")),
        creation: Some(tool("ext4-creation")),
        growth: Some(tool("ext4-growth")),
        migration: None,
        shrinkage: None,
        mount: Some(tool("ext4-mount")),
        opening: None,
        closing: None,
    };
    let file_system_parts = FileSystemParts {
        tools: Tools::from(tools_parts),
        mount_points: vec![MountPoint::from("/")],
        replication: Replication::First,
    };
    let partition_parts = PartitionLayerParts {
        name: LayerName::from("root"),
        number: PartitionNumber::from(1),
        openings: Vec::new(),
        subpool: None,
        file_system: Some(FileSystem::from(file_system_parts)),
        shrinkage: None,
    };
    PartitionLayer::from(partition_parts)
}

pub fn enrolled_declaration_factory(enrollment: Enrollment) -> Declaration {
    let tools_parts = ToolsParts {
        probe: None,
        creation: None,
        growth: None,
        migration: None,
        shrinkage: None,
        mount: None,
        opening: None,
        closing: None,
    };
    let unlocking_parts = UnlockingParts {
        tools: Tools::from(tools_parts),
        key_source: None,
        overhead: Overhead::from(0),
        enrollment: Some(enrollment),
    };
    let unlocking = Unlocking::from(unlocking_parts);
    partition_declaration_factory(root_partition_layer(), Some(unlocking))
}

fn partition_declaration_factory(
    partition: PartitionLayer,
    unlocking: Option<Unlocking>,
) -> Declaration {
    let role_table_parts = RoleTableParts {
        role: Role::from("target"),
        table: table_factory(),
    };
    let pool_parts = PoolParts {
        name: PoolName::from("system"),
        roles: vec![Role::from("target")],
        tables: vec![RoleTable::from(role_table_parts)],
        partitions: vec![partition],
    };
    let disk_parts = DiskDeclarationParts {
        role: Role::from("target"),
        serial: Serial::from(STORAGE_SERIAL),
        namespace: None,
    };
    let boot_code_parts = BootCodeParts {
        disk: None,
        efi_system: None,
        boot_tree: None,
        boot_mount_point: MountPoint::from("/"),
    };
    let parts = DeclarationParts {
        disks: vec![DiskDeclaration::from(disk_parts)],
        pools: vec![Pool::from(pool_parts)],
        unlocking,
        root_layers: Vec::new(),
        boot_code: BootCode::from(boot_code_parts),
        root_pool: PoolName::from("system"),
    };
    Declaration::from(parts)
}
