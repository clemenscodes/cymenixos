use transition_application::storage::loss::format::Format;
use transition_application::storage::loss::signature::Signature;

const FORMAT_TAG: &str = "TYPE";
const TABLE_TAG: &str = "PTTYPE";
const DOS_LABEL: &str = "dos";
const MBR_DESIGNATION: &str = "mbr";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ProbeReport {
    text: String,
}

impl From<String> for ProbeReport {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl ProbeReport {
    pub fn signature(&self) -> Signature {
        let maybe_format = self
            .maybe_tag_value(FORMAT_TAG)
            .or_else(|| self.maybe_tag_value(TABLE_TAG));
        match maybe_format {
            Some(format_text) => {
                let designation = if format_text == DOS_LABEL {
                    MBR_DESIGNATION
                } else {
                    format_text
                };
                let format = Format::from(designation);
                Signature::Presence { format }
            }
            None => Signature::Absence,
        }
    }

    fn maybe_tag_value(&self, tag: &str) -> Option<&str> {
        self.text.lines().find_map(|line| {
            line.strip_prefix(tag)
                .and_then(|remainder| remainder.strip_prefix('='))
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_file_system_is_its_type() {
        let report =
            ProbeReport::from("DEVNAME=/dev/vda2\nUUID=1234\nTYPE=ext4\nPTTYPE=dos\n".to_owned());

        let signature = report.signature();

        let format = Format::from("ext4");
        assert_eq!(signature, Signature::Presence { format });
    }

    #[test]
    fn a_dos_partition_table_is_a_master_boot_record() {
        let report =
            ProbeReport::from("DEVNAME=/dev/vda\nPTUUID=8f3c0d2e\nPTTYPE=dos\n".to_owned());

        let signature = report.signature();

        let format = Format::from("mbr");
        assert_eq!(signature, Signature::Presence { format });
    }

    #[test]
    fn the_entry_of_a_partition_alone_is_no_signature() {
        let report = ProbeReport::from("DEVNAME=/dev/vda1\nPART_ENTRY_SCHEME=gpt\nPART_ENTRY_TYPE=0fc63daf-8483-4772-8e79-3d69d8477de4\n".to_owned());

        let signature = report.signature();

        assert_eq!(signature, Signature::Absence);
    }
}
