pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tool::Tool;
use parts::ToolsParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Tools {
    probe: Option<Tool>,
    creation: Option<Tool>,
    growth: Option<Tool>,
    migration: Option<Tool>,
    shrinkage: Option<Tool>,
    mount: Option<Tool>,
    opening: Option<Tool>,
    closing: Option<Tool>,
}

impl Layer for Tools {
    type Layer = DomainLayer;
}

impl ValueObject for Tools {}

impl From<ToolsParts> for Tools {
    fn from(parts: ToolsParts) -> Self {
        let ToolsParts {
            probe,
            creation,
            growth,
            migration,
            shrinkage,
            mount,
            opening,
            closing,
        } = parts;
        Self {
            probe,
            creation,
            growth,
            migration,
            shrinkage,
            mount,
            opening,
            closing,
        }
    }
}

impl Tools {
    #[must_use]
    pub fn maybe_probe(&self) -> Option<&Tool> {
        self.probe.as_ref()
    }

    #[must_use]
    pub fn maybe_creation(&self) -> Option<&Tool> {
        self.creation.as_ref()
    }

    #[must_use]
    pub fn maybe_growth(&self) -> Option<&Tool> {
        self.growth.as_ref()
    }

    #[must_use]
    pub fn maybe_migration(&self) -> Option<&Tool> {
        self.migration.as_ref()
    }

    #[must_use]
    pub fn maybe_shrinkage(&self) -> Option<&Tool> {
        self.shrinkage.as_ref()
    }

    #[must_use]
    pub fn maybe_mount(&self) -> Option<&Tool> {
        self.mount.as_ref()
    }

    #[must_use]
    pub fn maybe_opening(&self) -> Option<&Tool> {
        self.opening.as_ref()
    }

    #[must_use]
    pub fn maybe_closing(&self) -> Option<&Tool> {
        self.closing.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tools_name_the_programs_a_layer_states_and_none_for_the_rest() {
        let parts = ToolsParts {
            probe: Some(Tool::from("ext4-probe")),
            creation: Some(Tool::from("ext4-creation")),
            growth: None,
            migration: None,
            shrinkage: None,
            mount: Some(Tool::from("ext4-mount")),
            opening: None,
            closing: None,
        };

        let tools = Tools::from(parts);

        assert_eq!(tools.maybe_probe(), Some(&Tool::from("ext4-probe")));
        assert_eq!(tools.maybe_growth(), None);
        assert_eq!(tools.maybe_mount(), Some(&Tool::from("ext4-mount")));
    }
}
