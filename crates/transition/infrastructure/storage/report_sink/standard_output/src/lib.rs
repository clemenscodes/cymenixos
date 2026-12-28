use std::io::Write as _;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::report_sink;
use transition_application::storage::loss::Loss;
use transition_application::storage::report::report_entry::ReportEntry;

const PROGRAM_NAME: &str = "cymenixos";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ReportSink;

impl From<()> for ReportSink {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for ReportSink {
    type Layer = InfrastructureLayer;
}

impl Adapter for ReportSink {}

impl Port for ReportSink {}

impl DrivenPort for ReportSink {}

fn entry_line(entry: &ReportEntry) -> String {
    format!("{PROGRAM_NAME}: {entry}")
}

fn loss_lines(loss: &Loss) -> Vec<String> {
    let serial = loss.serial();
    loss.contents()
        .iter()
        .map(|content| format!("{PROGRAM_NAME}: overwrite {serial}: {content}"))
        .collect()
}

fn text_line(text: &str) -> String {
    format!("{PROGRAM_NAME}: {text}")
}

impl report_sink::ReportSink for ReportSink {
    fn record_entry(&self, entry: &ReportEntry) {
        let line = entry_line(entry);
        writeln!(std::io::stdout(), "{line}").ok();
    }

    fn record_loss(&self, loss: &Loss) {
        for line in loss_lines(loss) {
            writeln!(std::io::stdout(), "{line}").ok();
        }
    }

    fn record_line(&self, text: &str) {
        let line = text_line(text);
        writeln!(std::io::stdout(), "{line}").ok();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::storage::declaration::device_path::DevicePath;
    use transition_application::storage::declaration::serial::Serial;
    use transition_application::storage::layer::report::Report;
    use transition_application::storage::loss::byte_size::ByteSize;
    use transition_application::storage::loss::content::Content;
    use transition_application::storage::loss::content::parts::ContentParts;
    use transition_application::storage::loss::format::Format;
    use transition_application::storage::loss::parts::LossParts;
    use transition_application::storage::report::report_entry::parts::ReportEntryParts;
    use transition_application::storage::report::subject::Subject;

    #[test]
    fn an_entry_is_its_report_and_its_subject() {
        let parts = ReportEntryParts {
            subject: Subject::from("system/vault luks"),
            serial: Serial::from("cymenixos-target"),
            report: Report::Missing,
        };
        let entry = ReportEntry::from(parts);

        let line = entry_line(&entry);

        assert_eq!(line, "cymenixos: missing system/vault luks");
    }

    #[test]
    fn a_loss_is_one_line_for_every_content() {
        let disk_parts = ContentParts {
            device: DevicePath::from("/dev/vda"),
            format: Some(Format::from("gpt")),
            label: None,
            size: ByteSize::from(1024 * 1024 * 1024),
        };
        let partition_parts = ContentParts {
            device: DevicePath::from("/dev/vda1"),
            format: None,
            label: None,
            size: ByteSize::from(1024 * 1024),
        };
        let parts = LossParts {
            serial: Serial::from("cymenixos-target"),
            contents: vec![Content::from(disk_parts), Content::from(partition_parts)],
        };
        let loss = Loss::from(parts);

        let lines = loss_lines(&loss);

        let expectation = vec![
            "cymenixos: overwrite cymenixos-target: /dev/vda 1.0 GiB gpt",
            "cymenixos: overwrite cymenixos-target: /dev/vda1 1.0 MiB without signature",
        ];
        assert_eq!(lines, expectation);
    }

    #[test]
    fn a_line_starts_with_the_program() {
        let text = "copied 312 store paths";

        let line = text_line(text);

        assert_eq!(line, "cymenixos: copied 312 store paths");
    }
}
