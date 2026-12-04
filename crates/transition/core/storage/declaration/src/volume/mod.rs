pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::device_path::DevicePath;
use crate::file_system::FileSystem;
use crate::layer_name::LayerName;
use crate::tools::Tools;
use parts::VolumeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Volume {
    name: LayerName,
    device: DevicePath,
    tools: Tools,
    file_system: Option<FileSystem>,
}

impl Layer for Volume {
    type Layer = DomainLayer;
}

impl ValueObject for Volume {}

impl From<VolumeParts> for Volume {
    fn from(parts: VolumeParts) -> Self {
        let VolumeParts {
            name,
            device,
            tools,
            file_system,
        } = parts;
        Self {
            name,
            device,
            tools,
            file_system,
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
    pub fn maybe_file_system(&self) -> Option<&FileSystem> {
        self.file_system.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    use crate::tool::Tool;
    use crate::tools::parts::ToolsParts;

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
    fn a_volume_keeps_its_name_its_device_and_no_file_system_unless_it_states_one() {
        let parts = VolumeParts {
            name: LayerName::from("state"),
            device: DevicePath::from("/dev/mapper/vault-state"),
            tools: tools_factory(None),
            file_system: None,
        };

        let volume = Volume::from(parts);

        assert_eq!(volume.name(), &LayerName::from("state"));
        assert_eq!(
            volume.device(),
            &DevicePath::from("/dev/mapper/vault-state")
        );
        assert_eq!(volume.maybe_file_system(), None);
    }

    #[test]
    fn a_volume_keeps_the_tools_its_subpool_states_for_it() {
        let parts = VolumeParts {
            name: LayerName::from("root"),
            device: DevicePath::from("vault/root"),
            tools: tools_factory(Some("/nix/store/a-zfs/bin/zfs-volume-probe")),
            file_system: None,
        };

        let volume = Volume::from(parts);

        assert_eq!(
            volume.tools().maybe_probe(),
            Some(&Tool::from("/nix/store/a-zfs/bin/zfs-volume-probe"))
        );
    }
}
