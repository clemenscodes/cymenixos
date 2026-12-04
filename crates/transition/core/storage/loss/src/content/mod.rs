pub mod parts;

use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_declaration::device_path::DevicePath;

use crate::byte_size::ByteSize;
use crate::format::Format;
use crate::label::Label;
use parts::ContentParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Content {
    device: DevicePath,
    format: Option<Format>,
    label: Option<Label>,
    size: ByteSize,
}

impl Layer for Content {
    type Layer = DomainLayer;
}

impl ValueObject for Content {}

impl From<ContentParts> for Content {
    fn from(parts: ContentParts) -> Self {
        let ContentParts {
            device,
            format,
            label,
            size,
        } = parts;
        Self {
            device,
            format,
            label,
            size,
        }
    }
}

impl Content {
    #[must_use]
    pub fn device(&self) -> &DevicePath {
        &self.device
    }

    #[must_use]
    pub fn maybe_format(&self) -> Option<&Format> {
        self.format.as_ref()
    }

    #[must_use]
    pub fn maybe_label(&self) -> Option<&Label> {
        self.label.as_ref()
    }

    #[must_use]
    pub fn size(&self) -> ByteSize {
        self.size
    }
}

impl fmt::Display for Content {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{} {}", self.device, self.size)?;
        match &self.format {
            Some(format) => write!(formatter, " {format}")?,
            None => write!(formatter, " without signature")?,
        }
        match &self.label {
            Some(label) => write!(formatter, " \"{label}\""),
            None => Ok(()),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_content_names_its_device_size_format_and_label() {
        let parts = ContentParts {
            device: DevicePath::from("/dev/vdb2"),
            format: Some(Format::from("ext4")),
            label: Some(Label::from("home")),
            size: ByteSize::from(412 * 1024 * 1024 * 1024),
        };

        let content = Content::from(parts);

        assert_eq!(content.to_string(), "/dev/vdb2 412.0 GiB ext4 \"home\"");
    }

    #[test]
    fn a_content_without_a_signature_says_so() {
        let parts = ContentParts {
            device: DevicePath::from("/dev/vdb"),
            format: None,
            label: None,
            size: ByteSize::from(1024),
        };

        let content = Content::from(parts);

        assert_eq!(content.to_string(), "/dev/vdb 1.0 KiB without signature");
    }
}
