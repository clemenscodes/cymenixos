use alloc::borrow::ToOwned;
use alloc::collections::BTreeMap;
use alloc::string::String;
use alloc::vec::Vec;

use crate::node_key::NodeKey;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct KeyResolution;

impl KeyResolution {
    #[must_use]
    pub fn matches(node_key: &str, requested: &NodeKey) -> bool {
        let node_segments: Vec<&str> = node_key.split('.').collect();
        node_segments.len() == requested.segments().len()
            && Self::shared_length(node_key, requested) == node_segments.len()
    }

    #[must_use]
    pub fn shared_length(node_key: &str, requested: &NodeKey) -> usize {
        node_key
            .split('.')
            .zip(requested.segments())
            .take_while(|(node_segment, requested_segment)| {
                node_segment == requested_segment || Self::placeholder_name(node_segment).is_some()
            })
            .count()
    }

    #[must_use]
    pub fn closest_key<'key>(node_keys: &[&'key str], requested: &NodeKey) -> &'key str {
        let mut closest_key = "";
        let mut closest_length = 0;
        for node_key in node_keys {
            let length = Self::shared_length(node_key, requested);
            if closest_key.is_empty() || length > closest_length {
                closest_key = node_key;
                closest_length = length;
            }
        }
        closest_key
    }

    #[must_use]
    pub fn entry_names(node_key: &str, requested: &NodeKey) -> BTreeMap<String, String> {
        node_key
            .split('.')
            .zip(requested.segments())
            .filter(|(node_segment, requested_segment)| node_segment != requested_segment)
            .filter_map(|(node_segment, requested_segment)| {
                Self::placeholder_name(node_segment)
                    .map(|name| (name.to_owned(), requested_segment.clone()))
            })
            .collect()
    }

    fn placeholder_name(segment: &str) -> Option<&str> {
        segment
            .strip_prefix('(')
            .and_then(|inner| inner.strip_suffix(')'))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_key_with_names_matches_the_key_of_its_node_with_placeholders() {
        let requested = NodeKey::from("flavors.desktop.session.shell");

        let presence = KeyResolution::matches("flavors.(flavor).session.shell", &requested);

        assert!(presence);
    }

    #[test]
    fn a_key_of_other_segments_matches_nothing() {
        let requested = NodeKey::from("flavors.desktop.session.foo");

        let presence = KeyResolution::matches("flavors.(flavor).session.shell", &requested);

        assert!(!presence);
    }

    #[test]
    fn a_key_with_fewer_segments_matches_nothing() {
        let requested = NodeKey::from("flavors.desktop");

        let presence = KeyResolution::matches("flavors.(flavor).session", &requested);

        assert!(!presence);
    }

    #[test]
    fn a_key_with_names_names_the_entry_of_every_placeholder() {
        let requested = NodeKey::from("preferences.clemens.applications.browsers");

        let names =
            KeyResolution::entry_names("preferences.(user).applications.browsers", &requested);

        let expectation = BTreeMap::from([("user".to_owned(), "clemens".to_owned())]);
        assert_eq!(names, expectation);
    }

    #[test]
    fn a_key_with_its_placeholders_names_no_entry() {
        let requested = NodeKey::from("preferences.(user).applications");

        let names = KeyResolution::entry_names("preferences.(user).applications", &requested);

        assert_eq!(names, BTreeMap::new());
    }
}
