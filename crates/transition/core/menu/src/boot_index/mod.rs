pub mod parts;

use core::fmt;

use parts::BootIndexParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct BootIndex {
    flavor_byte: u8,
    generation_byte: u8,
}

impl From<BootIndexParts> for BootIndex {
    fn from(parts: BootIndexParts) -> Self {
        let BootIndexParts {
            flavor_byte,
            ordinal,
        } = parts;
        let [generation_byte, ..] = ordinal.to_le_bytes();
        Self {
            flavor_byte,
            generation_byte,
        }
    }
}

impl fmt::Display for BootIndex {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(
            formatter,
            "{:02X}{:02X}",
            self.flavor_byte, self.generation_byte
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn a_boot_number_joins_the_byte_of_the_flavor_and_the_ordinal_as_upper_case_hexadecimal() {
        let parts = BootIndexParts {
            flavor_byte: 0xC3,
            ordinal: 5,
        };

        let boot_index = BootIndex::from(parts);

        assert_eq!(boot_index.to_string(), "C305");
    }

    #[test]
    fn a_boot_number_retains_the_ordinal_modulo_256() {
        let parts = BootIndexParts {
            flavor_byte: 0xC3,
            ordinal: 261,
        };

        let boot_index = BootIndex::from(parts);

        assert_eq!(boot_index.to_string(), "C305");
    }

    #[test]
    fn a_boot_number_pads_both_bytes_with_zeros() {
        let parts = BootIndexParts {
            flavor_byte: 0x0A,
            ordinal: 256,
        };

        let boot_index = BootIndex::from(parts);

        assert_eq!(boot_index.to_string(), "0A00");
    }
}
