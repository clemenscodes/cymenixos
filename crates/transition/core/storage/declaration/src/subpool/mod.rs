pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tools::Tools;
use crate::volume::Volume;
use parts::SubpoolParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Subpool {
    tools: Tools,
    volumes: Vec<Volume>,
}

impl Layer for Subpool {
    type Layer = DomainLayer;
}

impl ValueObject for Subpool {}

impl From<SubpoolParts> for Subpool {
    fn from(parts: SubpoolParts) -> Self {
        let SubpoolParts { tools, volumes } = parts;
        Self { tools, volumes }
    }
}

impl Subpool {
    #[must_use]
    pub fn tools(&self) -> &Tools {
        &self.tools
    }

    #[must_use]
    pub fn volumes(&self) -> &[Volume] {
        &self.volumes
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_subpool_without_volumes_states_none() {
        let parts = SubpoolParts {
            tools: crate::tools::Tools::from(crate::tools::parts::ToolsParts {
                probe: None,
                creation: None,
                growth: None,
                migration: None,
                shrinkage: None,
                mount: None,
                opening: None,
                closing: None,
            }),
            volumes: Vec::new(),
        };

        let subpool = Subpool::from(parts);

        assert_eq!(subpool.volumes(), []);
    }
}
