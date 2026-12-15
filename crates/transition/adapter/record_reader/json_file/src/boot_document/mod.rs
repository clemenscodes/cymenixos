mod files;
mod menu;

use serde::Deserialize;
use transition_application::boot::record::BootRecord;
use transition_application::boot::record::parts::BootRecordParts;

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
    #[serde(default)]
    firmware_selection: Option<String>,
    #[serde(default)]
    card_signature: bool,
}

impl From<BootDocument> for BootRecord {
    fn from(document: BootDocument) -> Self {
        let BootDocument {
            kernel,
            initramfs,
            parameters,
            menu,
            files,
            firmware_selection,
            card_signature,
        } = document;
        let parts = BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu: menu.into(),
            files: files.into(),
            firmware_selection,
            card_signature,
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::boot::record::menu::firmware::Firmware;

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
    fn a_boot_record_names_the_selection_of_its_entry_of_the_firmware() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu": {"path": "/m", "header": "", "entry_template": ""}, "files": {"directory": "/boot", "mount_point": "/"}, "firmware_selection": "/nix/store/a-selection/bin/firmware-selection-eac"}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        let record = document
            .map(BootRecord::from)
            .map_err(|error| error.to_string());
        let selection = record
            .as_ref()
            .map(|boot_record| boot_record.maybe_firmware_selection());
        assert_eq!(
            selection,
            Ok(Some("/nix/store/a-selection/bin/firmware-selection-eac"))
        );
    }

    #[test]
    fn a_boot_record_decodes_the_firmware_of_its_menu_as_a_structure_of_its_own() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu": {"path": "/m", "header": "", "entry_template": "", "firmware": {"entry_template": "bootnext @boot_index@\n", "flavors": {"eac": 195}, "list_path": "/boot/grub/firmware_generations"}}, "files": {"directory": "/boot", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        let record = document
            .map(BootRecord::from)
            .map_err(|error| error.to_string());
        let firmware = record
            .as_ref()
            .map(|boot_record| boot_record.menu().maybe_firmware());
        let template = firmware.map(|maybe_firmware| maybe_firmware.map(Firmware::entry_template));
        let list_path = firmware.map(|maybe_firmware| maybe_firmware.map(Firmware::list_path));
        assert_eq!(template, Ok(Some("bootnext @boot_index@\n")));
        assert_eq!(list_path, Ok(Some("/boot/grub/firmware_generations")));
    }

    #[test]
    fn a_boot_record_with_a_null_firmware_has_none() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu": {"path": "/m", "header": "", "entry_template": "", "firmware": null}, "files": {"directory": "/boot", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        let record = document
            .map(BootRecord::from)
            .map_err(|error| error.to_string());
        let firmware = record
            .as_ref()
            .map(|boot_record| boot_record.menu().maybe_firmware());
        assert_eq!(firmware, Ok(None));
    }

    #[test]
    fn a_boot_record_whose_firmware_lacks_the_path_of_its_list_is_an_error() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu": {"path": "/m", "header": "", "entry_template": "", "firmware": {"entry_template": "", "flavors": {"eac": 195}}}, "files": {"directory": "/boot", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }

    #[test]
    fn a_boot_record_with_the_firmware_fields_flat_in_its_menu_is_an_error() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu": {"path": "/m", "header": "", "entry_template": "", "firmware_entry_template": ""}, "files": {"directory": "/boot", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }

    #[test]
    fn a_boot_record_with_the_path_of_its_menu_beside_its_kernel_is_an_error() {
        let text = r#"{"kernel": "/k", "initramfs": "/i", "parameters": [], "menu_path": "/boot/grub/grub.cfg", "menu": {"path": "/m", "header": "", "entry_template": ""}, "files": {"directory": "/boot", "mount_point": "/"}}"#;

        let document: Result<BootDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
