use transition_core_storage_declaration::boot_code::BootCode;
use transition_core_storage_declaration::boot_code::parts::BootCodeParts;
use transition_core_storage_declaration::container::Container;
use transition_core_storage_declaration::container::parts::ContainerParts;
use transition_core_storage_declaration::declaration::Declaration;
use transition_core_storage_declaration::declaration::parts::DeclarationParts;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::disk_declaration::DiskDeclaration;
use transition_core_storage_declaration::disk_declaration::parts::DiskDeclarationParts;
use transition_core_storage_declaration::enrollment::Enrollment;
use transition_core_storage_declaration::file_system::FileSystem;
use transition_core_storage_declaration::file_system::parts::FileSystemParts;
use transition_core_storage_declaration::layer_name::LayerName;
use transition_core_storage_declaration::mapper_name::MapperName;
use transition_core_storage_declaration::mount_point::MountPoint;
use transition_core_storage_declaration::opening::Opening;
use transition_core_storage_declaration::opening::parts::OpeningParts;
use transition_core_storage_declaration::overhead::Overhead;
use transition_core_storage_declaration::partition_index::PartitionIndex;
use transition_core_storage_declaration::partition_layer::PartitionLayer;
use transition_core_storage_declaration::partition_layer::parts::PartitionLayerParts;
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
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::partition::Partition;
use transition_core_storage_partition::partition::parts::PartitionParts;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_partition::type_code::TypeCode;
use transition_core_storage_size::share::Share;
use transition_core_storage_size::size::Size;
use transition_core_storage_table::designation::Designation;
use transition_core_storage_table::reference::Reference;
use transition_core_storage_table::scheme::Scheme;
use transition_core_storage_table::scheme::carrier::Carrier;
use transition_core_storage_table::scheme::identity::Identity;
use transition_core_storage_table::scheme::limit::Limit;
use transition_core_storage_table::scheme::parts::SchemeParts;
use transition_core_storage_table::scheme::reserve::Reserve;
use transition_core_storage_table::scheme::slots::Slots;
use transition_core_storage_table::table::Table;
use transition_core_storage_table::table::parts::TableParts;

pub const STORAGE_SERIAL: &str = "S6B0NL0W000001";

fn tool(name: &str) -> Tool {
    Tool::from(name)
}

pub fn table_factory() -> Table {
    let scheme_parts = SchemeParts {
        designation: Designation::from("gpt"),
        identity: Identity::Stored,
        reserve: Reserve::Trailer {
            header_sector_count: 1,
            entry_byte_count: 16384,
        },
        slots: Slots::Unbounded,
        limit: Limit::Unbounded,
        carrier: Carrier::Table,
    };
    let partition_parts = PartitionParts {
        name: Name::from("root"),
        identifier: Identifier::from("root-identifier"),
        type_code: TypeCode::from("data-code"),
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
    let volume_container_parts = ContainerParts {
        file_system: Some(FileSystem::from(file_system_parts)),
        ..ContainerParts::default()
    };
    let volume_parts = VolumeParts {
        name: LayerName::from("root"),
        device: DevicePath::from("vault/root"),
        tools: tools_factory("dataset", &["probe", "creation"]),
        container: Container::from(volume_container_parts),
    };
    let subpool_parts = SubpoolParts {
        tools: tools_factory("pool", &["probe", "creation", "opening", "closing"]),
        volumes: vec![Volume::from(volume_parts)],
    };
    let container_parts = ContainerParts {
        subpool: Some(Subpool::from(subpool_parts)),
        ..ContainerParts::default()
    };
    let partition_parts = PartitionLayerParts {
        name: LayerName::from("root"),
        index: PartitionIndex::from(1),
        container: Container::from(container_parts),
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
    let container_parts = ContainerParts {
        file_system: Some(FileSystem::from(file_system_parts)),
        ..ContainerParts::default()
    };
    let partition_parts = PartitionLayerParts {
        name: LayerName::from("root"),
        index: PartitionIndex::from(1),
        container: Container::from(container_parts),
    };
    PartitionLayer::from(partition_parts)
}

fn file_system_factory(prefix: &str, mount_point: &str) -> FileSystem {
    let parts = FileSystemParts {
        tools: tools_factory(prefix, &["probe", "creation", "mount"]),
        mount_points: vec![MountPoint::from(mount_point)],
        replication: Replication::First,
    };
    FileSystem::from(parts)
}

fn file_system_container(prefix: &str, mount_point: &str) -> Container {
    let file_system = file_system_factory(prefix, mount_point);
    let parts = ContainerParts {
        file_system: Some(file_system),
        ..ContainerParts::default()
    };
    Container::from(parts)
}

fn subpool_factory(prefix: &str, volumes: Vec<Volume>) -> Subpool {
    let parts = SubpoolParts {
        tools: tools_factory(prefix, &["probe", "creation", "opening", "closing"]),
        volumes,
    };
    Subpool::from(parts)
}

fn subpool_container(prefix: &str, volumes: Vec<Volume>) -> Container {
    let subpool = subpool_factory(prefix, volumes);
    let parts = ContainerParts {
        subpool: Some(subpool),
        ..ContainerParts::default()
    };
    Container::from(parts)
}

fn volume_factory(name: &str, device: &str, container: Container) -> Volume {
    let parts = VolumeParts {
        name: LayerName::from(name),
        device: DevicePath::from(device),
        tools: tools_factory(name, &["probe", "creation"]),
        container,
    };
    Volume::from(parts)
}

fn disk_partition_layer(container: Container) -> PartitionLayer {
    let parts = PartitionLayerParts {
        name: LayerName::from("disk"),
        index: PartitionIndex::from(1),
        container,
    };
    PartitionLayer::from(parts)
}

fn opening_factory(mapper_name: &str) -> Opening {
    let device = format!("/dev/mapper/{mapper_name}");
    let parts = OpeningParts {
        mapper_name: MapperName::from(mapper_name),
        device: DevicePath::from(device),
    };
    Opening::from(parts)
}

pub fn encrypted_volume_declaration_factory() -> Declaration {
    let root_container = file_system_container("zfs", "/");
    let root = volume_factory("root", "vault/root", root_container);
    let zfs_subpool = subpool_factory("zfs-pool", vec![root]);
    let vault_container_parts = ContainerParts {
        openings: vec![opening_factory("system-disk-vault")],
        subpool: Some(zfs_subpool),
        ..ContainerParts::default()
    };
    let vault_container = Container::from(vault_container_parts);
    let vault = volume_factory("vault", "/dev/mapper/system-vault", vault_container);
    let home_file_system = file_system_factory("ext4", "/home");
    let home_container_parts = ContainerParts {
        openings: vec![opening_factory("system-disk-home")],
        file_system: Some(home_file_system),
        ..ContainerParts::default()
    };
    let home_container = Container::from(home_container_parts);
    let home = volume_factory("home", "/dev/mapper/system-home", home_container);
    let disk_container = subpool_container("lvm", vec![vault, home]);
    let unlocking_parts = UnlockingParts {
        tools: tools_factory("unlocking", &["probe", "creation", "opening", "closing"]),
        key_source: None,
        overhead: Overhead::from(0),
        enrollment: None,
        remote_unlock: false,
    };
    let unlocking = Unlocking::from(unlocking_parts);
    let partition = disk_partition_layer(disk_container);
    partition_declaration_factory(partition, Some(unlocking))
}

pub fn nested_declaration_factory() -> Declaration {
    let root_container = file_system_container("zfs", "/");
    let root = volume_factory("root", "vault/root", root_container);
    let inner_container = subpool_container("zfs-pool", vec![root]);
    let inner = volume_factory("inner", "/dev/mapper/middle-inner", inner_container);
    let vault_container = subpool_container("middle", vec![inner]);
    let vault = volume_factory("vault", "/dev/mapper/system-vault", vault_container);
    let swap_container = file_system_container("ext4", "/swap");
    let swap = volume_factory("swap", "/dev/mapper/system-swap", swap_container);
    let disk_container = subpool_container("lvm", vec![vault, swap]);
    let partition = disk_partition_layer(disk_container);
    partition_declaration_factory(partition, None)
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
        remote_unlock: true,
    };
    let unlocking = Unlocking::from(unlocking_parts);
    partition_declaration_factory(root_partition_layer(), Some(unlocking))
}

pub fn entire_disk_table_factory() -> Table {
    let scheme_parts = SchemeParts {
        designation: Designation::from("entire_disk"),
        identity: Identity::Stored,
        reserve: Reserve::Absence,
        slots: Slots::Unbounded,
        limit: Limit::Unbounded,
        carrier: Carrier::Disk,
    };
    let parts = TableParts {
        scheme: Scheme::from(scheme_parts),
        identifier: Identifier::from(STORAGE_SERIAL),
        reference: Reference::Identifier,
        partitions: Vec::new(),
    };
    Table::from(parts)
}

pub fn entire_disk_declaration_factory() -> Declaration {
    let table = entire_disk_table_factory();
    pool_declaration_factory(root_partition_layer(), None, table)
}

fn partition_declaration_factory(
    partition: PartitionLayer,
    unlocking: Option<Unlocking>,
) -> Declaration {
    let table = table_factory();
    pool_declaration_factory(partition, unlocking, table)
}

fn pool_declaration_factory(
    partition: PartitionLayer,
    unlocking: Option<Unlocking>,
    table: Table,
) -> Declaration {
    let role_table_parts = RoleTableParts {
        role: Role::from("target"),
        table,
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
