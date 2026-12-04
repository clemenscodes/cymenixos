use serde::Deserialize;
use transition_core_storage_table::designation::Designation;
use transition_core_storage_table::scheme::Scheme;
use transition_core_storage_table::scheme::identity::Identity;
use transition_core_storage_table::scheme::limit::Limit;
use transition_core_storage_table::scheme::parts::SchemeParts;
use transition_core_storage_table::scheme::reserve::Reserve;
use transition_core_storage_table::scheme::slots::Slots;
use transition_core_storage_table::scheme::type_codes::TypeCodes;
use transition_core_storage_table::scheme::type_codes::parts::TypeCodesParts;
use transition_core_storage_table::type_code::TypeCode;

const GPT_DESIGNATION: &str = "gpt";
const MBR_DESIGNATION: &str = "mbr";
const GPT_HEADER_SECTOR_COUNT: u64 = 1;
const GPT_ENTRY_BYTE_COUNT: u64 = 16384;
const GPT_DATA: &str = "0FC63DAF-8483-4772-8E79-3D69D8477DE4";
const GPT_EFI_SYSTEM: &str = "C12A7328-F81F-11D2-BA4B-00A0C93EC93B";
const GPT_BIOS_BOOT: &str = "21686148-6449-6E6F-744E-656564454649";
const MBR_SLOT_COUNT: usize = 4;
const MBR_SECTOR_LIMIT: u64 = 1 << 32;
const MBR_DATA: &str = "83";
const MBR_EFI_SYSTEM: &str = "ef";
const MBR_EXTENSION: &str = "5";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SchemeDocument {
    Gpt,
    Mbr,
}

impl From<SchemeDocument> for Scheme {
    fn from(document: SchemeDocument) -> Self {
        let parts = match document {
            SchemeDocument::Gpt => {
                let type_codes_parts = TypeCodesParts {
                    data: TypeCode::from(GPT_DATA),
                    efi_system: TypeCode::from(GPT_EFI_SYSTEM),
                    bios_boot: Some(TypeCode::from(GPT_BIOS_BOOT)),
                };
                SchemeParts {
                    designation: Designation::from(GPT_DESIGNATION),
                    identity: Identity::Stored,
                    reserve: Reserve::Trailer {
                        header_sector_count: GPT_HEADER_SECTOR_COUNT,
                        entry_byte_count: GPT_ENTRY_BYTE_COUNT,
                    },
                    slots: Slots::Unbounded,
                    limit: Limit::Unbounded,
                    type_codes: TypeCodes::from(type_codes_parts),
                }
            }
            SchemeDocument::Mbr => {
                let type_codes_parts = TypeCodesParts {
                    data: TypeCode::from(MBR_DATA),
                    efi_system: TypeCode::from(MBR_EFI_SYSTEM),
                    bios_boot: None,
                };
                SchemeParts {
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
                    type_codes: TypeCodes::from(type_codes_parts),
                }
            }
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_storage_partition::kind::Kind;

    #[test]
    fn a_master_boot_record_refuses_a_bios_boot_partition_and_has_four_slots() {
        let document = SchemeDocument::Mbr;

        let scheme = Scheme::from(document);

        assert_eq!(scheme.type_codes().maybe_type_code(Kind::BiosBoot), None);
        assert_eq!(scheme.slots().primary_count(5), 3);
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
        assert_eq!(
            scheme.type_codes().maybe_type_code(Kind::Data),
            Some(&TypeCode::from("0fc63daf-8483-4772-8e79-3d69d8477de4"))
        );
    }
}
