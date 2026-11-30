mod files;
mod menu;

use serde::Deserialize;
use transition_application::boot_record::BootRecord;
use transition_application::boot_record::parts::BootRecordParts;

use files::FilesDocument;
use menu::MenuDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct BootDocument {
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
    menu: MenuDocument,
    files: FilesDocument,
}

impl From<BootDocument> for BootRecord {
    fn from(document: BootDocument) -> Self {
        let BootDocument {
            kernel,
            initramfs,
            parameters,
            menu,
            files,
        } = document;
        let parts = BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu: menu.into(),
            files: files.into(),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_boot_record_decodes_its_menu_and_its_files_as_structures_of_their_own() {
        let text = r#"{"kernel": "/nix/store/a-linux/bzImage", "initramfs": "/nix/store/a-initrd/initrd", "parameters": ["quiet"], "menu": {"path": "/boot/grub/grub.cfg", "header": "set timeout=1\n", "entry_template": "entry @title@\n"}, "files": {"directory": "/boot/cymenixos", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        let record = document
            .map(BootRecord::from)
            .map_err(|error| error.to_string());
        let menu_path = record.as_ref().map(|boot_record| boot_record.menu().path());
        let mount_point = record
            .as_ref()
            .map(|boot_record| boot_record.files().mount_point());
        assert_eq!(menu_path, Ok("/boot/grub/grub.cfg"));
        assert_eq!(mount_point, Ok("/"));
    }

    #[test]
    fn a_boot_record_with_the_path_of_its_menu_beside_its_kernel_is_an_error() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu_path": "/boot/grub/grub.cfg", "menu": {"path": "/m", "header": "", "entry_template": ""}, "files": {"directory": "/boot", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
