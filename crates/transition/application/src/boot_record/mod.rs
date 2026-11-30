pub mod files;
pub mod menu;
pub mod parts;

use files::Files;
use menu::Menu;
use parts::BootRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecord {
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
    menu: Menu,
    files: Files,
}

impl From<BootRecordParts> for BootRecord {
    fn from(parts: BootRecordParts) -> Self {
        let BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu,
            files,
        } = parts;
        Self {
            kernel,
            initramfs,
            parameters,
            menu,
            files,
        }
    }
}

impl BootRecord {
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
    pub fn menu(&self) -> &Menu {
        &self.menu
    }

    #[must_use]
    pub fn files(&self) -> &Files {
        &self.files
    }
}
