pub mod parts;

use alloc::format;
use alloc::string::String;
use alloc::vec::Vec;

use parts::BootEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntry {
    title: String,
    flavor: String,
    ordinal: usize,
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
}

impl From<BootEntryParts> for BootEntry {
    fn from(parts: BootEntryParts) -> Self {
        let BootEntryParts {
            title,
            flavor,
            ordinal,
            kernel,
            initramfs,
            parameters,
        } = parts;
        Self {
            title,
            flavor,
            ordinal,
            kernel,
            initramfs,
            parameters,
        }
    }
}

impl BootEntry {
    #[must_use]
    pub fn title(&self) -> &str {
        &self.title
    }

    #[must_use]
    pub fn flavor(&self) -> &str {
        &self.flavor
    }

    #[must_use]
    pub const fn ordinal(&self) -> usize {
        self.ordinal
    }

    #[must_use]
    pub fn kernel(&self) -> &str {
        &self.kernel
    }

    #[must_use]
    pub fn initramfs(&self) -> &str {
        &self.initramfs
    }

    #[must_use]
    pub fn parameters(&self) -> &[String] {
        &self.parameters
    }

    #[must_use]
    pub fn identifier(&self) -> String {
        format!("{}-{}", self.flavor, self.ordinal)
    }
}
