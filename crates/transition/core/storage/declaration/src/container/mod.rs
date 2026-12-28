pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::file_system::FileSystem;
use crate::opening::Opening;
use crate::subpool::Subpool;
use crate::tool::Tool;
use parts::ContainerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Container {
    openings: Vec<Opening>,
    subpool: Option<Subpool>,
    file_system: Option<FileSystem>,
    shrinkage: Option<Tool>,
}

impl Layer for Container {
    type Layer = DomainLayer;
}

impl ValueObject for Container {}

impl From<ContainerParts> for Container {
    fn from(parts: ContainerParts) -> Self {
        let ContainerParts {
            openings,
            subpool,
            file_system,
            shrinkage,
        } = parts;
        Self {
            openings,
            subpool,
            file_system,
            shrinkage,
        }
    }
}

impl Container {
    #[must_use]
    pub fn openings(&self) -> &[Opening] {
        &self.openings
    }

    #[must_use]
    pub fn maybe_subpool(&self) -> Option<&Subpool> {
        self.subpool.as_ref()
    }

    #[must_use]
    pub fn maybe_file_system(&self) -> Option<&FileSystem> {
        self.file_system.as_ref()
    }

    #[must_use]
    pub fn maybe_shrinkage(&self) -> Option<&Tool> {
        self.shrinkage.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    use crate::device_path::DevicePath;
    use crate::mapper_name::MapperName;
    use crate::opening::parts::OpeningParts;

    #[test]
    fn a_container_retains_its_openings_and_its_shrinkage() {
        let opening_parts = OpeningParts {
            mapper_name: MapperName::from("system-vault"),
            device: DevicePath::from("/dev/mapper/system-vault"),
        };
        let opening = Opening::from(opening_parts);
        let parts = ContainerParts {
            openings: vec![opening.clone()],
            subpool: None,
            file_system: None,
            shrinkage: Some(Tool::from("ext4-shrinkage")),
        };

        let container = Container::from(parts);

        assert_eq!(container.openings(), &[opening]);
        assert_eq!(
            container.maybe_shrinkage(),
            Some(&Tool::from("ext4-shrinkage"))
        );
        assert_eq!(container.maybe_subpool(), None);
        assert_eq!(container.maybe_file_system(), None);
    }

    #[test]
    fn a_container_without_any_layer_states_none() {
        let parts = ContainerParts::default();

        let container = Container::from(parts);

        assert_eq!(container.openings(), &[]);
        assert_eq!(container.maybe_subpool(), None);
    }
}
