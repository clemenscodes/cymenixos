use core::fmt;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Node {
    path: String,
}

impl From<&str> for Node {
    fn from(path: &str) -> Self {
        let owned_path = path.to_owned();
        Self { path: owned_path }
    }
}

impl fmt::Display for Node {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.path)
    }
}

impl Layer for Node {
    type Layer = DomainLayer;
}

impl ValueObject for Node {}

impl domain_driven_design_core::identifier::Identifier for Node {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_node_displays_its_path() {
        let path = "/dev/vda3";

        let node = Node::from(path);

        assert_eq!(node.to_string(), path);
    }
}
