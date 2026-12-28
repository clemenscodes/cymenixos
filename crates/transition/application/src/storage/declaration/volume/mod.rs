pub mod parts;

use crate::storage::declaration::container::Container;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::tools::Tools;
use parts::VolumeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Volume {
    name: LayerName,
    device: DevicePath,
    tools: Tools,
    container: Container,
}

impl From<VolumeParts> for Volume {
    fn from(parts: VolumeParts) -> Self {
        let VolumeParts {
            name,
            device,
            tools,
            container,
        } = parts;
        Self {
            name,
            device,
            tools,
            container,
        }
    }
}

impl Volume {
    #[must_use]
    pub fn name(&self) -> &LayerName {
        &self.name
    }

    #[must_use]
    pub fn device(&self) -> &DevicePath {
        &self.device
    }

    #[must_use]
    pub fn tools(&self) -> &Tools {
        &self.tools
    }

    #[must_use]
    pub fn container(&self) -> &Container {
        &self.container
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    use crate::storage::declaration::container::parts::ContainerParts;
    use crate::storage::declaration::mapper_name::MapperName;
    use crate::storage::declaration::opening::Opening;
    use crate::storage::declaration::opening::parts::OpeningParts;
    use crate::storage::declaration::subpool::Subpool;
    use crate::storage::declaration::subpool::parts::SubpoolParts;
    use crate::storage::declaration::tool::Tool;
    use crate::storage::declaration::tools::parts::ToolsParts;

    fn tools_factory(probe: Option<&str>) -> Tools {
        Tools::from(ToolsParts {
            probe: probe.map(Tool::from),
            creation: None,
            growth: None,
            migration: None,
            shrinkage: None,
            mount: None,
            opening: None,
            closing: None,
        })
    }

    #[test]
    fn a_volume_retains_its_name_its_device_and_no_file_system_unless_it_states_one() {
        let parts = VolumeParts {
            name: LayerName::from("state"),
            device: DevicePath::from("/dev/mapper/vault-state"),
            tools: tools_factory(None),
            container: Container::default(),
        };

        let volume = Volume::from(parts);

        assert_eq!(volume.name(), &LayerName::from("state"));
        assert_eq!(
            volume.device(),
            &DevicePath::from("/dev/mapper/vault-state")
        );
        assert_eq!(volume.container().maybe_file_system(), None);
    }

    #[test]
    fn a_volume_retains_the_tools_its_subpool_states_for_it() {
        let parts = VolumeParts {
            name: LayerName::from("root"),
            device: DevicePath::from("vault/root"),
            tools: tools_factory(Some("/nix/store/a-zfs/bin/zfs-volume-probe")),
            container: Container::default(),
        };

        let volume = Volume::from(parts);

        assert_eq!(
            volume.tools().maybe_probe(),
            Some(&Tool::from("/nix/store/a-zfs/bin/zfs-volume-probe"))
        );
    }

    #[test]
    fn a_volume_retains_its_opening_and_the_subpool_below_it() {
        let opening_parts = OpeningParts {
            mapper_name: MapperName::from("system-disk-vault"),
            device: DevicePath::from("/dev/mapper/system-disk-vault"),
        };
        let subpool_parts = SubpoolParts {
            tools: tools_factory(None),
            volumes: Vec::new(),
        };
        let container_parts = ContainerParts {
            openings: vec![Opening::from(opening_parts)],
            subpool: Some(Subpool::from(subpool_parts)),
            file_system: None,
            shrinkage: None,
        };
        let parts = VolumeParts {
            name: LayerName::from("vault"),
            device: DevicePath::from("/dev/mapper/system-vault"),
            tools: tools_factory(None),
            container: Container::from(container_parts),
        };

        let volume = Volume::from(parts);

        let mapper_names: Vec<&MapperName> = volume
            .container()
            .openings()
            .iter()
            .map(Opening::mapper_name)
            .collect();
        assert_eq!(mapper_names, vec![&MapperName::from("system-disk-vault")]);
        assert!(volume.container().maybe_subpool().is_some());
    }
}
