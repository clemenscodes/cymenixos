pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_declaration::serial::Serial;

use crate::content::Content;
use parts::LossParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Loss {
    serial: Serial,
    contents: Vec<Content>,
}

impl Layer for Loss {
    type Layer = DomainLayer;
}

impl ValueObject for Loss {}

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
    use crate::byte_size::ByteSize;
    use crate::content::parts::ContentParts;
    use transition_core_storage_declaration::device_path::DevicePath;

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
