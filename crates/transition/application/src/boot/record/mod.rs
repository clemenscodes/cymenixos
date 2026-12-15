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
    firmware_selection: Option<String>,
    card_signature: bool,
}

impl From<BootRecordParts> for BootRecord {
    fn from(parts: BootRecordParts) -> Self {
        let BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu,
            files,
            firmware_selection,
            card_signature,
        } = parts;
        Self {
            kernel,
            initramfs,
            parameters,
            menu,
            files,
            firmware_selection,
            card_signature,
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

    #[must_use]
    pub fn maybe_firmware_selection(&self) -> Option<&str> {
        self.firmware_selection.as_deref()
    }

    #[must_use]
    pub const fn card_signature(&self) -> bool {
        self.card_signature
    }
}
