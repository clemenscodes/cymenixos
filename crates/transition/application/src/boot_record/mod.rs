#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecord {
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
    menu_path: String,
    menu_header: String,
    entry_template: String,
    boot_directory: String,
    boot_mount_point: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecordParts {
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
    pub menu_path: String,
    pub menu_header: String,
    pub entry_template: String,
    pub boot_directory: String,
    pub boot_mount_point: String,
}

impl From<BootRecordParts> for BootRecord {
    fn from(parts: BootRecordParts) -> Self {
        let BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        } = parts;
        Self {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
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
    pub fn menu_path(&self) -> &str {
        &self.menu_path
    }

    #[must_use]
    pub fn menu_header(&self) -> &str {
        &self.menu_header
    }

    #[must_use]
    pub fn entry_template(&self) -> &str {
        &self.entry_template
    }

    #[must_use]
    pub fn boot_directory(&self) -> &str {
        &self.boot_directory
    }

    #[must_use]
    pub fn boot_mount_point(&self) -> &str {
        &self.boot_mount_point
    }
}
