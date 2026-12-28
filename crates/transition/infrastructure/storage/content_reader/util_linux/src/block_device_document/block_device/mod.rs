use serde::Deserialize;
use transition_application::storage::declaration::device_path::DevicePath;
use transition_application::storage::loss::byte_size::ByteSize;
use transition_application::storage::loss::content::Content;
use transition_application::storage::loss::content::parts::ContentParts;
use transition_application::storage::loss::format::Format;
use transition_application::storage::loss::label::Label;

const DOS_LABEL: &str = "dos";
const MBR_DESIGNATION: &str = "mbr";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
pub struct BlockDeviceDocument {
    path: String,
    size: u64,
    fstype: Option<String>,
    label: Option<String>,
    pttype: Option<String>,
    #[serde(default)]
    children: Vec<BlockDeviceDocument>,
}

impl BlockDeviceDocument {
    pub fn children(&self) -> &[BlockDeviceDocument] {
        &self.children
    }

    pub fn top_level_content(&self) -> Content {
        let maybe_table_format = self.pttype.as_deref().map(|table_type| {
            if table_type == DOS_LABEL {
                Format::from(MBR_DESIGNATION)
            } else {
                Format::from(table_type)
            }
        });
        let maybe_file_system_format = self.fstype.as_deref().map(Format::from);
        let format = maybe_file_system_format.or(maybe_table_format);
        self.content(format)
    }

    pub fn nested_content(&self) -> Content {
        let format = self.fstype.as_deref().map(Format::from);
        self.content(format)
    }

    fn content(&self, format: Option<Format>) -> Content {
        let parts = ContentParts {
            device: DevicePath::from(self.path.as_str()),
            format,
            label: self.label.as_deref().map(Label::from),
            size: ByteSize::from(self.size),
        };
        Content::from(parts)
    }
}
