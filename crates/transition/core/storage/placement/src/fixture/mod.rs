use transition_core_storage_disk::disk::Disk;
use transition_core_storage_disk::disk::parts::DiskParts;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_disk::extent::parts::ExtentParts;
use transition_core_storage_disk::sector_size::SectorSize;
use transition_core_storage_inventory::entry::Entry;
use transition_core_storage_inventory::entry::parts::EntryParts;
use transition_core_storage_inventory::inventory::Inventory;
use transition_core_storage_inventory::node::Node;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::kind::Kind;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::partition::Partition;
use transition_core_storage_partition::partition::parts::PartitionParts;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_size::quantity::Quantity;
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

use crate::layout::Layout;
use crate::slot::Slot;

pub const MEBIBYTE: u64 = 1024 * 1024;
pub const GIBIBYTE: u64 = 1024 * MEBIBYTE;

pub fn unbounded_scheme() -> Scheme {
    let type_codes_parts = TypeCodesParts {
        data: TypeCode::from("data-code"),
        efi_system: TypeCode::from("efi-code"),
        bios_boot: Some(TypeCode::from("boot-code")),
    };
    let parts = SchemeParts {
        designation: Designation::from("unbounded"),
        identity: Identity::Stored,
        reserve: Reserve::Trailer {
            header_sector_count: 1,
            entry_byte_count: 16384,
        },
        slots: Slots::Unbounded,
        limit: Limit::Unbounded,
        type_codes: TypeCodes::from(type_codes_parts),
    };
    Scheme::from(parts)
}

pub fn slotted_scheme() -> Scheme {
    let type_codes_parts = TypeCodesParts {
        data: TypeCode::from("data-code"),
        efi_system: TypeCode::from("efi-code"),
        bios_boot: None,
    };
    let parts = SchemeParts {
        designation: Designation::from("slotted"),
        identity: Identity::Positional,
        reserve: Reserve::Absence,
        slots: Slots::Bounded {
            slot_count: 4,
            extension: TypeCode::from("extension-code"),
        },
        limit: Limit::Bounded {
            sector_count: 1 << 32,
            alternative: Designation::from("unbounded"),
        },
        type_codes: TypeCodes::from(type_codes_parts),
    };
    Scheme::from(parts)
}

pub fn disk_factory(
    byte_count: u64,
    sector_byte_count: u64,
) -> Result<Disk, transition_core_storage_disk::Error> {
    let sector_size = SectorSize::try_from(sector_byte_count)?;
    let capacity = Quantity::from(byte_count);
    let parts = DiskParts {
        capacity,
        sector_size,
    };
    Ok(Disk::from(parts))
}

pub fn amount(mebibyte_count: u64) -> Size {
    let quantity = Quantity::from(mebibyte_count * MEBIBYTE);
    Size::Amount { quantity }
}

pub fn share(scaled_percentage: u64, denominator: u64) -> Size {
    let share = Share::Fraction {
        scaled_percentage,
        denominator,
    };
    Size::Share { share }
}

pub fn whole() -> Size {
    let share = Share::Whole;
    Size::Share { share }
}

pub fn creation_factory(name: &str, kind: Kind, size: Size) -> Partition {
    let identifier_text = format!("{name}-identifier");
    let parts = PartitionParts {
        name: Name::from(name),
        identifier: Identifier::from(identifier_text),
        kind,
        preservation: Preservation::Creation { size },
    };
    Partition::from(parts)
}

pub fn foreign_factory(name: &str, identifier: &str) -> Partition {
    let parts = PartitionParts {
        name: Name::from(name),
        identifier: Identifier::from(identifier),
        kind: Kind::Data,
        preservation: Preservation::Foreign,
    };
    Partition::from(parts)
}

pub fn table_factory(scheme: Scheme, partitions: Vec<Partition>) -> Table {
    reference_table_factory(scheme, partitions, Reference::Identifier)
}

pub fn reference_table_factory(
    scheme: Scheme,
    partitions: Vec<Partition>,
    reference: Reference,
) -> Table {
    let parts = TableParts {
        scheme,
        identifier: Identifier::from("table-identifier"),
        reference,
        partitions,
    };
    Table::from(parts)
}

pub fn entry_factory(position: usize, start: u64, sector_count: u64, identifier: &str) -> Entry {
    let node_path = format!("/dev/vda{position}");
    let extent_parts = ExtentParts {
        start,
        sector_count,
    };
    let parts = EntryParts {
        node: Node::from(node_path.as_str()),
        position,
        extent: Extent::from(extent_parts),
        type_code: TypeCode::from("foreign-code"),
        identifier: Identifier::from(identifier),
        name: Some(Name::from("foreign name")),
    };
    Entry::from(parts)
}

pub fn inventory_factory(designation_text: &str, entries: Vec<Entry>) -> Inventory {
    let designation = Designation::from(designation_text);
    Inventory::Table {
        designation,
        entries,
    }
}

pub fn entry_parts(layout: &Layout) -> Vec<EntryParts> {
    let mut position = 0;
    let mut entry_parts = Vec::new();
    for slot in layout.slots() {
        let parts = match slot {
            Slot::Partition { placement } => {
                position = placement.position();
                let node_path = format!("/dev/vda{position}");
                EntryParts {
                    node: Node::from(node_path.as_str()),
                    position,
                    extent: placement.extent(),
                    type_code: placement.type_code().clone(),
                    identifier: placement.identifier().clone(),
                    name: placement.maybe_table_name().cloned(),
                }
            }
            Slot::Extension { extent, type_code } => {
                position += 1;
                let node_path = format!("/dev/vda{position}");
                let identifier_text = format!("extension-{position}");
                EntryParts {
                    node: Node::from(node_path.as_str()),
                    position,
                    extent: *extent,
                    type_code: type_code.clone(),
                    identifier: Identifier::from(identifier_text),
                    name: None,
                }
            }
        };
        entry_parts.push(parts);
    }
    entry_parts
}

pub fn mirror_inventory(layout: &Layout, entry_parts: Vec<EntryParts>) -> Inventory {
    let designation = layout.scheme().designation().clone();
    let entries = entry_parts.into_iter().map(Entry::from).collect();
    Inventory::Table {
        designation,
        entries,
    }
}

pub fn extents(layout: &Layout) -> Vec<[u64; 2]> {
    layout
        .slots()
        .iter()
        .map(|slot| {
            let extent = slot.extent();
            [extent.start(), extent.sector_count()]
        })
        .collect()
}
