use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

const UNITS: [&str; 5] = ["B", "KiB", "MiB", "GiB", "TiB"];
const STEP: u64 = 1024;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct ByteSize {
    byte_count: u64,
}

impl Layer for ByteSize {
    type Layer = DomainLayer;
}

impl ValueObject for ByteSize {}

impl From<u64> for ByteSize {
    fn from(byte_count: u64) -> Self {
        Self { byte_count }
    }
}

impl ByteSize {
    #[must_use]
    pub fn byte_count(self) -> u64 {
        self.byte_count
    }
}

impl fmt::Display for ByteSize {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let mut whole = self.byte_count;
        let mut tenths: u64 = 0;
        let mut unit_index: usize = 0;
        while whole >= STEP && unit_index + 1 < UNITS.len() {
            tenths = (whole % STEP) * 10 / STEP;
            whole /= STEP;
            unit_index += 1;
        }
        let unit = UNITS[unit_index];
        if unit_index == 0 {
            write!(formatter, "{whole} {unit}")
        } else {
            write!(formatter, "{whole}.{tenths} {unit}")
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_size_reads_in_the_largest_unit_with_one_decimal() {
        let sizes = [
            512,
            1_536,
            412 * 1024 * 1024 * 1024,
            3 * 1024 * 1024 * 1024 * 1024,
        ];

        let texts = sizes.map(|byte_count| ByteSize::from(byte_count).to_string());

        assert_eq!(texts, ["512 B", "1.5 KiB", "412.0 GiB", "3.0 TiB"]);
    }
}
