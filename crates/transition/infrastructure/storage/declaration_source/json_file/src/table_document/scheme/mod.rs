use serde::Deserialize;
use transition_application::storage::partition::type_code::TypeCode;
use transition_application::storage::table::designation::Designation;
use transition_application::storage::table::scheme::Scheme;
use transition_application::storage::table::scheme::carrier::Carrier;
use transition_application::storage::table::scheme::identity::Identity;
use transition_application::storage::table::scheme::limit::Limit;
use transition_application::storage::table::scheme::parts::SchemeParts;
use transition_application::storage::table::scheme::reserve::Reserve;
use transition_application::storage::table::scheme::slots::Slots;

const GPT_DESIGNATION: &str = "gpt";
const MBR_DESIGNATION: &str = "mbr";
const ENTIRE_DISK_DESIGNATION: &str = "entire_disk";
const GPT_HEADER_SECTOR_COUNT: u64 = 1;
const GPT_ENTRY_BYTE_COUNT: u64 = 16384;
const MBR_SLOT_COUNT: usize = 4;
const MBR_SECTOR_LIMIT: u64 = 1 << 32;
const MBR_EXTENSION: &str = "5";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SchemeDocument {
    Gpt,
    Mbr,
    EntireDisk,
}

impl From<SchemeDocument> for Scheme {
    fn from(document: SchemeDocument) -> Self {
        let parts = match document {
            SchemeDocument::Gpt => SchemeParts {
                designation: Designation::from(GPT_DESIGNATION),
                identity: Identity::Stored,
                reserve: Reserve::Trailer {
                    header_sector_count: GPT_HEADER_SECTOR_COUNT,
                    entry_byte_count: GPT_ENTRY_BYTE_COUNT,
                },
                slots: Slots::Unbounded,
                limit: Limit::Unbounded,
                carrier: Carrier::Table,
            },
            SchemeDocument::Mbr => SchemeParts {
                designation: Designation::from(MBR_DESIGNATION),
                identity: Identity::Positional,
                reserve: Reserve::Absence,
                slots: Slots::Bounded {
                    slot_count: MBR_SLOT_COUNT,
                    extension: TypeCode::from(MBR_EXTENSION),
                },
                limit: Limit::Bounded {
                    sector_count: MBR_SECTOR_LIMIT,
                    alternative: Designation::from(GPT_DESIGNATION),
                },
                carrier: Carrier::Table,
            },
            SchemeDocument::EntireDisk => SchemeParts {
                designation: Designation::from(ENTIRE_DISK_DESIGNATION),
                identity: Identity::Stored,
                reserve: Reserve::Absence,
                slots: Slots::Unbounded,
                limit: Limit::Unbounded,
                carrier: Carrier::Disk,
            },
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_master_boot_record_has_four_slots_and_positional_identities() {
        let document = SchemeDocument::Mbr;

        let scheme = Scheme::from(document);

        let slots = Slots::Bounded {
            slot_count: 4,
            extension: TypeCode::from(MBR_EXTENSION),
        };
        assert_eq!(scheme.slots(), &slots);
        assert_eq!(scheme.identity(), Identity::Positional);
    }

    #[test]
    fn a_guid_partition_table_stores_identities_and_reserves_its_trailer() {
        let document = SchemeDocument::Gpt;

        let scheme = Scheme::from(document);

        let reserve = Reserve::Trailer {
            header_sector_count: 1,
            entry_byte_count: 16384,
        };
        assert_eq!(scheme.reserve(), reserve);
        assert_eq!(scheme.identity(), Identity::Stored);
        assert_eq!(scheme.carrier(), Carrier::Table);
    }

    #[test]
    fn an_entire_disk_is_the_carrier_of_its_partition_and_reserves_nothing() {
        let document = SchemeDocument::EntireDisk;

        let scheme = Scheme::from(document);

        assert_eq!(scheme.carrier(), Carrier::Disk);
        assert_eq!(scheme.reserve(), Reserve::Absence);
        assert_eq!(scheme.designation(), &Designation::from("entire_disk"));
    }
}
