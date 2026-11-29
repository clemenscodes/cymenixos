use serde::Deserialize;
use transition_application::boot_record::BootRecord;
use transition_application::boot_record::BootRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct BootDocument {
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
    menu_path: String,
    menu_header: String,
    entry_template: String,
    boot_directory: String,
    boot_mount_point: String,
}

impl From<BootDocument> for BootRecord {
    fn from(document: BootDocument) -> Self {
        let BootDocument {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        } = document;
        let parts = BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        };
        Self::from(parts)
    }
}
