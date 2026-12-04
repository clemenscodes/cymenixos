pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::device_path::DevicePath;
use crate::mapper_name::MapperName;
use parts::OpeningParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Opening {
    mapper_name: MapperName,
    device: DevicePath,
}

impl Layer for Opening {
    type Layer = DomainLayer;
}

impl ValueObject for Opening {}

impl From<OpeningParts> for Opening {
    fn from(parts: OpeningParts) -> Self {
        let OpeningParts {
            mapper_name,
            device,
        } = parts;
        Self {
            mapper_name,
            device,
        }
    }
}

impl Opening {
    #[must_use]
    pub fn mapper_name(&self) -> &MapperName {
        &self.mapper_name
    }

    #[must_use]
    pub fn device(&self) -> &DevicePath {
        &self.device
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_opening_names_the_device_mapper_and_the_opened_device() {
        let parts = OpeningParts {
            mapper_name: MapperName::from("system-vault"),
            device: DevicePath::from("/dev/mapper/system-vault"),
        };

        let opening = Opening::from(parts);

        assert_eq!(opening.mapper_name(), &MapperName::from("system-vault"));
        assert_eq!(
            opening.device(),
            &DevicePath::from("/dev/mapper/system-vault")
        );
    }
}
