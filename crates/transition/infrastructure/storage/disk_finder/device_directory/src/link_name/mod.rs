use transition_application::storage::declaration::disk_declaration::DiskDeclaration;

const PARTITION_MARKER: &str = "-part";
const INSTANCE_MARKER: char = '-';
const INSTANCE_SEPARATOR: char = ':';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LinkName {
    text: String,
}

impl From<String> for LinkName {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl LinkName {
    pub fn designates(&self, disk: &DiskDeclaration) -> bool {
        if self.partition_presence() {
            return false;
        }
        let serial = disk.serial();
        let stem = self.instance_stem();
        if let Some(namespace) = disk.maybe_namespace() {
            let suffix = format!("_{serial}_{namespace}");
            stem.ends_with(&suffix)
        } else {
            let underscore_suffix = format!("_{serial}");
            let hyphen_suffix = format!("-{serial}");
            stem.ends_with(&underscore_suffix) || stem.ends_with(&hyphen_suffix)
        }
    }

    fn instance_stem(&self) -> &str {
        let Some((stem, instance)) = self.text.rsplit_once(INSTANCE_MARKER) else {
            return &self.text;
        };
        let Some((target, unit)) = instance.split_once(INSTANCE_SEPARATOR) else {
            return &self.text;
        };
        let index_presence = |text: &str| {
            !text.is_empty() && text.chars().all(|character| character.is_ascii_digit())
        };
        if index_presence(target) && index_presence(unit) {
            stem
        } else {
            &self.text
        }
    }

    fn partition_presence(&self) -> bool {
        let stem = self
            .text
            .trim_end_matches(|character: char| character.is_ascii_digit());
        let digit_presence = stem.len() < self.text.len();
        digit_presence && stem.ends_with(PARTITION_MARKER)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::storage::declaration::disk_declaration::parts::DiskDeclarationParts;
    use transition_application::storage::declaration::namespace::Namespace;
    use transition_application::storage::declaration::role::Role;
    use transition_application::storage::declaration::serial::Serial;

    fn disk_factory(serial: &str, namespace: Option<u64>) -> DiskDeclaration {
        let parts = DiskDeclarationParts {
            role: Role::from("target"),
            serial: Serial::from(serial),
            namespace: namespace.map(Namespace::from),
        };
        DiskDeclaration::from(parts)
    }

    #[test]
    fn a_link_ending_in_the_serial_designates_the_disk() {
        let disk = disk_factory("cymenixos-target", None);
        let names = [
            LinkName::from("virtio-cymenixos-target".to_owned()),
            LinkName::from("ata-QEMU_HARDDISK_cymenixos-target".to_owned()),
        ];

        let designations = names.map(|name| name.designates(&disk));

        assert_eq!(designations, [true, true]);
    }

    #[test]
    fn a_link_of_usb_designates_the_disk_behind_its_instance() {
        let disk = disk_factory("4C530001234", None);
        let names = [
            LinkName::from("usb-SanDisk_Cruzer_4C530001234-0:0".to_owned()),
            LinkName::from("usb-SanDisk_Cruzer_4C530001234-0:0-part1".to_owned()),
            LinkName::from("usb-SanDisk_Cruzer_X4C530001234-0:0".to_owned()),
        ];

        let designations = names.map(|name| name.designates(&disk));

        assert_eq!(designations, [true, false, false]);
    }

    #[test]
    fn a_link_of_a_partition_never_designates_the_disk() {
        let disk = disk_factory("cymenixos-target", None);
        let name = LinkName::from("virtio-cymenixos-target-part2".to_owned());

        let designation = name.designates(&disk);

        assert!(!designation);
    }

    #[test]
    fn a_namespace_demands_its_suffix() {
        let disk = disk_factory("S4EVNF0M", Some(1));
        let names = [
            LinkName::from("nvme-Samsung_SSD_970_S4EVNF0M_1".to_owned()),
            LinkName::from("nvme-Samsung_SSD_970_S4EVNF0M".to_owned()),
            LinkName::from("nvme-Samsung_SSD_970_S4EVNF0M_2".to_owned()),
        ];

        let designations = names.map(|name| name.designates(&disk));

        assert_eq!(designations, [true, false, false]);
    }

    #[test]
    fn a_serial_inside_a_longer_serial_designates_nothing() {
        let disk = disk_factory("target", None);
        let name = LinkName::from("virtio-cymenixos_targets".to_owned());

        let designation = name.designates(&disk);

        assert!(!designation);
    }
}
