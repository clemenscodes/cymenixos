use std::collections::BTreeMap;
use std::collections::BTreeSet;

use crate::cost::Cost;
use crate::manifest_entry::ManifestEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Manifest {
    entries: Vec<ManifestEntry>,
}

impl From<Vec<ManifestEntry>> for Manifest {
    fn from(entries: Vec<ManifestEntry>) -> Self {
        Self { entries }
    }
}

impl Manifest {
    #[must_use]
    pub fn change_cost(&self, next: &Self) -> Cost {
        let current_ports = self.port_entries();
        let next_ports = next.port_entries();
        let port_names: BTreeSet<&str> = current_ports
            .keys()
            .chain(next_ports.keys())
            .copied()
            .collect();
        let mut highest_cost = Cost::Sameness;
        for port_name in port_names {
            let empty: Vec<&ManifestEntry> = Vec::new();
            let current_entries = current_ports.get(port_name).unwrap_or(&empty);
            let next_entries = next_ports.get(port_name).unwrap_or(&empty);
            let cost = Self::port_change_cost(current_entries, next_entries);
            highest_cost = highest_cost.max(cost);
        }
        highest_cost
    }

    fn port_entries(&self) -> BTreeMap<&str, Vec<&ManifestEntry>> {
        let mut entries: BTreeMap<&str, Vec<&ManifestEntry>> = BTreeMap::new();
        for entry in &self.entries {
            let port_name = entry.port_name();
            entries.entry(port_name).or_default().push(entry);
        }
        entries
    }

    fn port_change_cost(
        current_entries: &[&ManifestEntry],
        next_entries: &[&ManifestEntry],
    ) -> Cost {
        let current_adapters: BTreeSet<&str> = current_entries
            .iter()
            .map(|entry| entry.adapter_name())
            .collect();
        let next_adapters: BTreeSet<&str> = next_entries
            .iter()
            .map(|entry| entry.adapter_name())
            .collect();
        let all_entries = current_entries.iter().chain(next_entries.iter());
        if current_adapters != next_adapters {
            return all_entries
                .map(|entry| entry.adapter_cost())
                .max()
                .unwrap_or(Cost::Activation);
        }
        let current_digests: BTreeSet<&str> =
            current_entries.iter().map(|entry| entry.digest()).collect();
        let next_digests: BTreeSet<&str> =
            next_entries.iter().map(|entry| entry.digest()).collect();
        if current_digests == next_digests {
            return Cost::Sameness;
        }
        all_entries
            .map(|entry| entry.setting_cost())
            .max()
            .unwrap_or(Cost::Activation)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::manifest_entry::ManifestEntryParts;

    mod fixture {
        use super::*;

        pub fn entry_factory(
            port_name: &str,
            adapter_name: &str,
            digest: &str,
            adapter_cost: Cost,
            setting_costs: Vec<Cost>,
        ) -> ManifestEntry {
            let parts = ManifestEntryParts {
                port_name: port_name.to_owned(),
                adapter_name: adapter_name.to_owned(),
                digest: digest.to_owned(),
                adapter_cost,
                setting_costs,
            };
            ManifestEntry::from(parts)
        }
    }

    #[test]
    fn equal_manifests_cost_no_change() {
        let entry = fixture::entry_factory(
            "startup.kernel",
            "linux",
            "a",
            Cost::Reboot,
            vec![Cost::Activation],
        );
        let manifest = Manifest::from(vec![entry]);

        let cost = manifest.change_cost(&manifest);

        assert_eq!(cost, Cost::Sameness);
    }

    #[test]
    fn a_change_of_settings_costs_the_highest_cost_of_the_settings() {
        let current = fixture::entry_factory(
            "startup.kernel",
            "linux",
            "a",
            Cost::Reboot,
            vec![Cost::Reboot],
        );
        let next = fixture::entry_factory(
            "startup.kernel",
            "linux",
            "b",
            Cost::Reboot,
            vec![Cost::Reboot],
        );
        let current_manifest = Manifest::from(vec![current]);
        let next_manifest = Manifest::from(vec![next]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Reboot);
    }

    #[test]
    fn a_replaced_adapter_costs_the_cost_of_its_port() {
        let current = fixture::entry_factory(
            "startup.bootloader",
            "grub_bios",
            "a",
            Cost::Migration,
            Vec::new(),
        );
        let next = fixture::entry_factory(
            "startup.bootloader",
            "limine",
            "b",
            Cost::Migration,
            Vec::new(),
        );
        let current_manifest = Manifest::from(vec![current]);
        let next_manifest = Manifest::from(vec![next]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Migration);
    }

    #[test]
    fn a_new_text_editor_costs_an_activation() {
        let kernel =
            fixture::entry_factory("startup.kernel", "linux", "a", Cost::Reboot, Vec::new());
        let editor = fixture::entry_factory(
            "environment.text_editor",
            "zed",
            "z",
            Cost::Activation,
            Vec::new(),
        );
        let current_manifest = Manifest::from(vec![kernel.clone()]);
        let next_manifest = Manifest::from(vec![kernel, editor]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Activation);
    }
}
