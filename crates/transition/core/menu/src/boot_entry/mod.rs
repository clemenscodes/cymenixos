#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntry {
    title: String,
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntryParts {
    pub title: String,
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
}

impl From<BootEntryParts> for BootEntry {
    fn from(parts: BootEntryParts) -> Self {
        let BootEntryParts {
            title,
            kernel,
            initramfs,
            parameters,
        } = parts;
        Self {
            title,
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
}
