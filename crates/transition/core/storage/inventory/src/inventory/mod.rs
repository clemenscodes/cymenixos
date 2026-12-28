use alloc::vec::Vec;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_table::designation::Designation;

use crate::entry::Entry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Inventory {
    Absence,
    Table {
        designation: Designation,
        entries: Vec<Entry>,
    },
}

impl Inventory {
    #[must_use]
    pub fn entries(&self) -> &[Entry] {
        match self {
            Self::Absence => &[],
            Self::Table { entries, .. } => entries,
        }
    }

    #[must_use]
    pub fn maybe_designation(&self) -> Option<&Designation> {
        match self {
            Self::Absence => None,
            Self::Table { designation, .. } => Some(designation),
        }
    }

    #[must_use]
    pub fn maybe_entry(&self, identifier: &Identifier) -> Option<&Entry> {
        self.entries()
            .iter()
            .find(|entry| entry.identifier() == identifier)
    }

    #[must_use]
    pub fn maybe_entry_with_name(&self, name: &Name) -> Option<&Entry> {
        self.entries()
            .iter()
            .find(|entry| entry.maybe_name() == Some(name))
    }

    #[must_use]
    pub fn maybe_entry_in_position(&self, position: usize) -> Option<&Entry> {
        self.entries()
            .iter()
            .find(|entry| entry.position() == position)
    }
}

impl Layer for Inventory {
    type Layer = DomainLayer;
}

impl ValueObject for Inventory {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::vec;
    use transition_core_storage_disk::extent::Extent;
    use transition_core_storage_disk::extent::parts::ExtentParts;
    use transition_core_storage_partition::type_code::TypeCode;

    use crate::entry::parts::EntryParts;
    use crate::node::Node;

    fn entry_factory(position: usize, identifier: &str, name: &str) -> Entry {
        let extent_parts = ExtentParts {
            start: 2048,
            sector_count: 2048,
        };
        let parts = EntryParts {
            node: Node::from("/dev/vda1"),
            position,
            extent: Extent::from(extent_parts),
            type_code: TypeCode::from("83"),
            identifier: Identifier::from(identifier),
            name: Some(Name::from(name)),
        };
        Entry::from(parts)
    }

    #[test]
    fn an_entry_is_looked_up_by_its_identifier_and_by_its_position() {
        let first = entry_factory(1, "AA-01", "first");
        let second = entry_factory(2, "aa-02", "second");
        let inventory = Inventory::Table {
            designation: Designation::from("slotted"),
            entries: vec![first.clone(), second.clone()],
        };
        let identifier = Identifier::from("aa-01");

        let identified_entry = inventory.maybe_entry(&identifier);

        assert_eq!(identified_entry, Some(&first));
        assert_eq!(
            inventory.maybe_entry_with_name(&Name::from("second")),
            Some(&second)
        );
        assert_eq!(inventory.maybe_entry_in_position(2), Some(&second));
        assert_eq!(inventory.maybe_entry_in_position(3), None);
    }

    #[test]
    fn an_absent_table_has_no_entries_and_no_designation() {
        let inventory = Inventory::Absence;

        let entries = inventory.entries();

        assert_eq!(entries, []);
        assert_eq!(inventory.maybe_designation(), None);
    }
}
