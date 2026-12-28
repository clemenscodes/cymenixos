use alloc::collections::BTreeMap;
use alloc::collections::BTreeSet;
use alloc::vec::Vec;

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
        let current_instances = self.instance_entries();
        let next_instances = next.instance_entries();
        let instance_paths: BTreeSet<&str> = current_instances
            .keys()
            .chain(next_instances.keys())
            .copied()
            .collect();
        let mut highest_cost = Cost::Sameness;
        for instance_path in instance_paths {
            let empty: Vec<&ManifestEntry> = Vec::new();
            let current_entries = current_instances.get(instance_path).unwrap_or(&empty);
            let next_entries = next_instances.get(instance_path).unwrap_or(&empty);
            let cost = Self::instance_change_cost(current_entries, next_entries);
            highest_cost = highest_cost.max(cost);
        }
        highest_cost
    }

    fn instance_entries(&self) -> BTreeMap<&str, Vec<&ManifestEntry>> {
        let mut entries: BTreeMap<&str, Vec<&ManifestEntry>> = BTreeMap::new();
        for entry in &self.entries {
            let instance_path = entry.instance_path();
            entries.entry(instance_path).or_default().push(entry);
        }
        entries
    }

    fn instance_change_cost(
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
        let current_digests: BTreeSet<&str> =
            current_entries.iter().map(|entry| entry.digest()).collect();
        let next_digests: BTreeSet<&str> =
            next_entries.iter().map(|entry| entry.digest()).collect();
        let all_entries: Vec<&ManifestEntry> = current_entries
            .iter()
            .chain(next_entries.iter())
            .copied()
            .collect();
        let adapter_cost = if current_adapters == next_adapters {
            Cost::Sameness
        } else {
            all_entries
                .iter()
                .map(|entry| entry.adapter_cost())
                .max()
                .unwrap_or(Cost::Activation)
        };
        let setting_cost = if current_digests == next_digests {
            Cost::Sameness
        } else {
            all_entries
                .iter()
                .map(|entry| entry.setting_cost())
                .max()
                .unwrap_or(Cost::Activation)
        };
        adapter_cost.max(setting_cost)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::manifest_entry::parts::ManifestEntryParts;
    use alloc::borrow::ToOwned;
    use alloc::vec;

    mod fixture {
        use super::*;

        pub fn entry_factory(
            instance_path: &str,
            adapter_name: &str,
            digest: &str,
            adapter_cost: Cost,
            setting_costs: Vec<Cost>,
        ) -> ManifestEntry {
            let parts = ManifestEntryParts {
                instance_path: instance_path.to_owned(),
                adapter_name: adapter_name.to_owned(),
                digest: digest.to_owned(),
                adapter_cost,
                setting_costs,
            };
            ManifestEntry::from(parts)
        }

        pub fn manifest_factory(entries: Vec<ManifestEntry>) -> Manifest {
            Manifest::from(entries)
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
        let manifest = fixture::manifest_factory(vec![entry]);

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
        let current_manifest = fixture::manifest_factory(vec![current]);
        let next_manifest = fixture::manifest_factory(vec![next]);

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
        let current_manifest = fixture::manifest_factory(vec![current]);
        let next_manifest = fixture::manifest_factory(vec![next]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Migration);
    }

    #[test]
    fn a_replaced_adapter_whose_settings_change_costs_the_higher_of_its_port_and_its_settings() {
        let current = fixture::entry_factory(
            "startup.init",
            "runit",
            "a",
            Cost::Activation,
            vec![Cost::Reboot],
        );
        let next = fixture::entry_factory(
            "startup.init",
            "openrc",
            "b",
            Cost::Activation,
            vec![Cost::Reboot],
        );
        let current_manifest = fixture::manifest_factory(vec![current]);
        let next_manifest = fixture::manifest_factory(vec![next]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Reboot);
    }

    #[test]
    fn a_new_audio_server_costs_an_activation() {
        let kernel =
            fixture::entry_factory("startup.kernel", "linux", "a", Cost::Reboot, Vec::new());
        let audio_server = fixture::entry_factory(
            "audio.server",
            "pipewire",
            "p",
            Cost::Activation,
            Vec::new(),
        );
        let current_manifest = fixture::manifest_factory(vec![kernel.clone()]);
        let next_manifest = fixture::manifest_factory(vec![kernel, audio_server]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Activation);
    }
}
