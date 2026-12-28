pub mod node;

use alloc::vec::Vec;

use crate::tree::node::TreeNode;

const SEPARATOR: u8 = 0;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PackageTree {
    nodes: Vec<TreeNode>,
}

impl From<Vec<TreeNode>> for PackageTree {
    fn from(mut nodes: Vec<TreeNode>) -> Self {
        nodes.sort();
        Self { nodes }
    }
}

impl PackageTree {
    #[must_use]
    pub fn encoded_bytes(&self) -> Vec<u8> {
        let mut encoded_bytes = b"tree".to_vec();
        encoded_bytes.push(SEPARATOR);
        for node in &self.nodes {
            encoded_bytes.extend_from_slice(node.path().as_bytes());
            encoded_bytes.push(SEPARATOR);
            encoded_bytes.extend_from_slice(node.kind().label().as_bytes());
            encoded_bytes.push(SEPARATOR);
            encoded_bytes.extend_from_slice(node.kind().content());
            encoded_bytes.push(SEPARATOR);
        }
        encoded_bytes
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::tree::node::TreeNodeParts;
    use crate::tree::node::kind::NodeKind;
    use alloc::borrow::ToOwned;
    use alloc::vec;

    fn node_factory(path: &str, kind: NodeKind) -> TreeNode {
        TreeNode::from(TreeNodeParts {
            path: path.to_owned(),
            kind,
        })
    }

    #[test]
    fn the_encoding_of_a_tree_ignores_the_order_of_its_nodes() {
        let link = node_factory(
            "bin/sh",
            NodeKind::Link {
                target: "bash".to_owned(),
            },
        );
        let directory = node_factory("bin", NodeKind::Directory);
        let tree = PackageTree::from(vec![link.clone(), directory.clone()]);
        let reversed_tree = PackageTree::from(vec![directory, link]);

        let encoded_bytes = tree.encoded_bytes();

        assert_eq!(encoded_bytes, reversed_tree.encoded_bytes());
    }

    #[test]
    fn an_executable_file_encodes_apart_from_a_plain_file_of_the_same_bytes() {
        let plain_tree = PackageTree::from(vec![node_factory(
            "tool",
            NodeKind::PlainFile { digest: [1; 32] },
        )]);
        let executable_tree = PackageTree::from(vec![node_factory(
            "tool",
            NodeKind::ExecutableFile { digest: [1; 32] },
        )]);

        let encoded_bytes = plain_tree.encoded_bytes();

        assert_ne!(encoded_bytes, executable_tree.encoded_bytes());
    }
}
