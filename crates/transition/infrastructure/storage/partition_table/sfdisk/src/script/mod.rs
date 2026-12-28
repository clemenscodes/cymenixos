use core::fmt;

use transition_application::storage::arrangement::Arrangement;
use transition_application::storage::arrangement::layout::Layout;
use transition_application::storage::arrangement::slot::Slot;
use transition_application::storage::table::scheme::identity::Identity;

use crate::Error;

const GPT_DESIGNATION: &str = "gpt";
const MBR_DESIGNATION: &str = "mbr";
const GPT_LABEL: &str = "gpt";
const DOS_LABEL: &str = "dos";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Script {
    text: String,
}

impl TryFrom<&Layout> for Script {
    type Error = Error;

    fn try_from(layout: &Layout) -> Result<Self, Self::Error> {
        let scheme = layout.scheme();
        let designation_text = scheme.designation().text();
        let label = if designation_text == GPT_DESIGNATION {
            GPT_LABEL
        } else if designation_text == MBR_DESIGNATION {
            DOS_LABEL
        } else {
            let designation = designation_text.to_owned();
            return Err(Error::Designation { designation });
        };
        let identifier = layout.identifier();
        let sector_byte_count = layout.sector_size().byte_count();
        let mut lines = vec![
            format!("label: {label}"),
            format!("label-id: {identifier}"),
            "unit: sectors".to_owned(),
            format!("sector-size: {sector_byte_count}"),
            String::new(),
        ];
        for slot in layout.slots() {
            let extent = slot.extent();
            let start = extent.start();
            let sector_count = extent.sector_count();
            let line = match slot {
                Slot::Partition { arrangement } => {
                    let type_code = arrangement.type_code();
                    let base = format!("start={start}, size={sector_count}, type={type_code}");
                    match scheme.identity() {
                        Identity::Stored => Self::identity_line(&base, arrangement),
                        Identity::Positional => base,
                    }
                }
                Slot::Extension { type_code, .. } => {
                    format!("start={start}, size={sector_count}, type={type_code}")
                }
            };
            lines.push(line);
        }
        let mut text = lines.join("\n");
        text.push('\n');
        Ok(Self { text })
    }
}

impl Script {
    fn identity_line(base: &str, arrangement: &Arrangement) -> String {
        let identifier = arrangement.identifier();
        match arrangement.maybe_table_name() {
            Some(name) => {
                let name_text = name.text();
                let plain = name_text.chars().all(|character| {
                    character.is_ascii_alphanumeric() || matches!(character, '_' | '-' | '.')
                });
                if plain {
                    format!("{base}, uuid={identifier}, name={name_text}")
                } else {
                    format!("{base}, uuid={identifier}, name=\"{name_text}\"")
                }
            }
            None => format!("{base}, uuid={identifier}"),
        }
    }
}

impl fmt::Display for Script {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::storage::arrangement::layout::parts::LayoutParts;
    use transition_application::storage::disk::Disk;
    use transition_application::storage::disk::parts::DiskParts;
    use transition_application::storage::disk::sector_size::SectorSize;
    use transition_application::storage::inventory::Inventory;
    use transition_application::storage::partition::Partition;
    use transition_application::storage::partition::identifier::Identifier;
    use transition_application::storage::partition::name::Name;
    use transition_application::storage::partition::parts::PartitionParts;
    use transition_application::storage::partition::preservation::Preservation;
    use transition_application::storage::partition::type_code::TypeCode;
    use transition_application::storage::size::Size;
    use transition_application::storage::size::quantity::Quantity;
    use transition_application::storage::table::Table;
    use transition_application::storage::table::designation::Designation;
    use transition_application::storage::table::parts::TableParts;
    use transition_application::storage::table::reference::Reference;
    use transition_application::storage::table::scheme::Scheme;
    use transition_application::storage::table::scheme::carrier::Carrier;
    use transition_application::storage::table::scheme::limit::Limit;
    use transition_application::storage::table::scheme::parts::SchemeParts;
    use transition_application::storage::table::scheme::reserve::Reserve;
    use transition_application::storage::table::scheme::slots::Slots;

    type Outcome = Result<(), Box<dyn core::error::Error>>;

    fn scheme_factory(designation: &str, identity: Identity, slots: Slots) -> Scheme {
        let parts = SchemeParts {
            designation: Designation::from(designation),
            identity,
            reserve: Reserve::Trailer {
                header_sector_count: 1,
                entry_byte_count: 16384,
            },
            slots,
            limit: Limit::Unbounded,
            carrier: Carrier::Table,
        };
        Scheme::from(parts)
    }

    fn partition_factory(
        name: &str,
        type_code: &str,
        size_text: &str,
    ) -> Result<Partition, Box<dyn core::error::Error>> {
        let size = Size::try_from(size_text)?;
        let identifier_text = format!("{name}-uuid");
        let parts = PartitionParts {
            name: Name::from(name),
            identifier: Identifier::from(identifier_text),
            type_code: TypeCode::from(type_code),
            preservation: Preservation::Creation { size },
        };
        Ok(Partition::from(parts))
    }

    fn layout_factory(
        scheme: Scheme,
        partitions: Vec<Partition>,
    ) -> Result<Layout, Box<dyn core::error::Error>> {
        let sector_size = SectorSize::try_from(512)?;
        let disk_parts = DiskParts {
            capacity: Quantity::from(1024 * 1024 * 1024),
            sector_size,
        };
        let table_parts = TableParts {
            scheme,
            identifier: Identifier::from("0x8F3C0D2E"),
            reference: Reference::Identifier,
            partitions,
        };
        let table = Table::from(table_parts);
        let inventory = Inventory::Absence;
        let parts = LayoutParts {
            table: &table,
            disk: Disk::from(disk_parts),
            inventory: &inventory,
        };
        let layout = Layout::try_from(parts)?;
        Ok(layout)
    }

    #[test]
    fn a_table_with_identities_states_the_uuid_and_the_name_of_every_partition() -> Outcome {
        let scheme = scheme_factory("gpt", Identity::Stored, Slots::Unbounded);
        let partitions = vec![
            partition_factory("bios_boot", "boot", "1M")?,
            partition_factory("efi_system", "ef", "100M")?,
            partition_factory("data of mine", "DATA", "100%")?,
        ];
        let layout = layout_factory(scheme, partitions)?;

        let script = Script::try_from(&layout)?;

        let expectation = "label: gpt
label-id: 0x8f3c0d2e
unit: sectors
sector-size: 512

start=2048, size=2048, type=boot, uuid=bios_boot-uuid, name=bios_boot
start=4096, size=204800, type=ef, uuid=efi_system-uuid, name=efi_system
start=208896, size=1888223, type=data, uuid=data of mine-uuid, name=\"data of mine\"
";
        assert_eq!(script.to_string(), expectation);
        Ok(())
    }

    #[test]
    fn a_positional_table_with_an_extension_lists_its_logical_partitions_after_it() -> Outcome {
        let slots = Slots::Bounded {
            slot_count: 4,
            extension: TypeCode::from("5"),
        };
        let scheme = scheme_factory("mbr", Identity::Positional, slots);
        let partitions = vec![
            partition_factory("first", "ef", "100M")?,
            partition_factory("second", "DATA", "100M")?,
            partition_factory("third", "DATA", "100M")?,
            partition_factory("fourth", "DATA", "100M")?,
            partition_factory("fifth", "DATA", "100%")?,
        ];
        let layout = layout_factory(scheme, partitions)?;

        let script = Script::try_from(&layout)?;

        let expectation = "label: dos
label-id: 0x8f3c0d2e
unit: sectors
sector-size: 512

start=2048, size=204800, type=ef
start=206848, size=204800, type=data
start=411648, size=204800, type=data
start=616448, size=1480671, type=5
start=618496, size=204800, type=data
start=825344, size=1271775, type=data
";
        assert_eq!(script.to_string(), expectation);
        Ok(())
    }

    #[test]
    fn a_designation_without_a_label_is_an_error() -> Outcome {
        let scheme = scheme_factory("sun", Identity::Positional, Slots::Unbounded);
        let partitions = vec![partition_factory("root", "DATA", "100%")?];
        let layout = layout_factory(scheme, partitions)?;

        let script = Script::try_from(&layout);

        let designation = "sun".to_owned();
        assert_eq!(script, Err(Error::Designation { designation }));
        Ok(())
    }
}
