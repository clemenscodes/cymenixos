mod block_device;

use serde::Deserialize;
use transition_application::storage::loss::content::Content;

use block_device::BlockDeviceDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
pub struct BlockDeviceListDocument {
    blockdevices: Vec<BlockDeviceDocument>,
}

impl BlockDeviceListDocument {
    pub fn contents(&self) -> Vec<Content> {
        let mut contents = Vec::new();
        for device in &self.blockdevices {
            let device_content = device.top_level_content();
            contents.push(device_content);
            let mut pending: Vec<&BlockDeviceDocument> = device.children().iter().rev().collect();
            while let Some(nested_device) = pending.pop() {
                let nested_content = nested_device.nested_content();
                contents.push(nested_content);
                let children = nested_device.children();
                pending.extend(children.iter().rev());
            }
        }
        contents
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_disk_lists_itself_and_every_nested_device_in_order() -> Result<(), serde_json::Error> {
        let text = r#"{"blockdevices": [{"path": "/dev/vda", "size": 1073741824, "fstype": null, "label": null, "pttype": "dos", "children": [
          {"path": "/dev/vda1", "size": 104857600, "fstype": "vfat", "label": "EFI", "pttype": "dos"},
          {"path": "/dev/vda2", "size": 967835648, "fstype": "crypto_LUKS", "label": null, "pttype": "dos", "children": [
            {"path": "/dev/mapper/vault", "size": 951058432, "fstype": "ext4", "label": "root", "pttype": null}
          ]},
          {"path": "/dev/vda3", "size": 1048576, "fstype": null, "label": null, "pttype": "dos"}
        ]}]}"#;
        let document: BlockDeviceListDocument = serde_json::from_str(text)?;

        let contents = document.contents();

        let descriptions: Vec<String> = contents.iter().map(ToString::to_string).collect();
        let expectation = vec![
            "/dev/vda 1.0 GiB mbr",
            "/dev/vda1 100.0 MiB vfat \"EFI\"",
            "/dev/vda2 923.0 MiB crypto_LUKS",
            "/dev/mapper/vault 907.0 MiB ext4 \"root\"",
            "/dev/vda3 1.0 MiB without signature",
        ];
        assert_eq!(descriptions, expectation);
        Ok(())
    }
}
