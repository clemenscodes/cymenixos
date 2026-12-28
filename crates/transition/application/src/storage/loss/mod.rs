pub mod byte_size;
pub mod content;
pub mod format;
pub mod label;
pub mod parts;
pub mod signature;

use crate::storage::declaration::serial::Serial;
use crate::storage::loss::content::Content;
use parts::LossParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Loss {
    serial: Serial,
    contents: Vec<Content>,
}

impl From<LossParts> for Loss {
    fn from(parts: LossParts) -> Self {
        let LossParts { serial, contents } = parts;
        Self { serial, contents }
    }
}

impl Loss {
    #[must_use]
    pub fn serial(&self) -> &Serial {
        &self.serial
    }

    #[must_use]
    pub fn contents(&self) -> &[Content] {
        &self.contents
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage::declaration::device_path::DevicePath;
    use crate::storage::loss::byte_size::ByteSize;
    use crate::storage::loss::content::parts::ContentParts;

    #[test]
    fn a_loss_names_its_disk_and_everything_on_it() {
        let content_parts = ContentParts {
            device: DevicePath::from("/dev/vdb"),
            format: None,
            label: None,
            size: ByteSize::from(4 * 1024 * 1024 * 1024),
        };
        let content = Content::from(content_parts);
        let parts = LossParts {
            serial: Serial::from("S6B0NL0W000001"),
            contents: vec![content.clone()],
        };

        let loss = Loss::from(parts);

        assert_eq!(loss.serial(), &Serial::from("S6B0NL0W000001"));
        assert_eq!(loss.contents(), &[content]);
    }
}
