use alloc::vec::Vec;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_layer::report::Report;

use crate::report_entry::ReportEntry;
use crate::report_verdict::ReportVerdict;
use crate::serial::Serial;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct StorageReport {
    entries: Vec<ReportEntry>,
}

impl Layer for StorageReport {
    type Layer = DomainLayer;
}

impl ValueObject for StorageReport {}

impl FromIterator<ReportEntry> for StorageReport {
    fn from_iter<EntriesType: IntoIterator<Item = ReportEntry>>(
        entry_sequence: EntriesType,
    ) -> Self {
        let entries = entry_sequence.into_iter().collect();
        Self { entries }
    }
}

impl StorageReport {
    #[must_use]
    pub fn entries(&self) -> &[ReportEntry] {
        &self.entries
    }

    #[must_use]
    pub fn verdict(&self) -> ReportVerdict {
        let reports: Vec<Report> = self.entries.iter().map(ReportEntry::report).collect();
        if reports.contains(&Report::Contradiction) {
            return ReportVerdict::Contradiction;
        }
        if reports.contains(&Report::Locked) {
            return ReportVerdict::Lock;
        }
        if reports.contains(&Report::Migration) {
            return ReportVerdict::Migration;
        }
        let change_presence = reports.iter().any(|report| {
            matches!(
                report,
                Report::Missing | Report::Incomplete | Report::Overwrite
            )
        });
        if change_presence {
            ReportVerdict::Change
        } else {
            ReportVerdict::Agreement
        }
    }

    #[must_use]
    pub fn contradicting_serials(&self) -> Vec<Serial> {
        self.report_serials(Report::Contradiction)
    }

    #[must_use]
    pub fn overwritten_serials(&self) -> Vec<Serial> {
        self.report_serials(Report::Overwrite)
    }

    fn report_serials(&self, report: Report) -> Vec<Serial> {
        let mut serials: Vec<Serial> = Vec::new();
        for entry in &self.entries {
            let serial = entry.serial();
            if entry.report() == report && !serials.contains(serial) {
                serials.push(serial.clone());
            }
        }
        serials
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::report_entry::parts::ReportEntryParts;
    use crate::subject::Subject;
    use alloc::vec;

    fn entry(subject: &str, serial: &str, report: Report) -> ReportEntry {
        let parts = ReportEntryParts {
            subject: Subject::from(subject),
            serial: Serial::from(serial),
            report,
        };
        ReportEntry::from(parts)
    }

    #[test]
    fn a_report_of_present_layers_is_an_agreement() {
        let storage_report =
            StorageReport::from_iter([entry("pool system disk target", "one", Report::Present)]);

        let verdict = storage_report.verdict();

        assert_eq!(verdict, ReportVerdict::Agreement);
    }

    #[test]
    fn a_missing_layer_or_a_planned_overwrite_is_a_change() {
        let missing =
            StorageReport::from_iter([entry("file system system.root", "one", Report::Missing)]);
        let overwrite =
            StorageReport::from_iter([entry("pool system disk target", "one", Report::Overwrite)]);

        let verdicts = [missing.verdict(), overwrite.verdict()];

        assert_eq!(verdicts, [ReportVerdict::Change, ReportVerdict::Change]);
    }

    #[test]
    fn a_contradiction_outranks_a_migration_and_a_migration_outranks_a_change() {
        let contradiction = StorageReport::from_iter([
            entry("pool system disk target", "one", Report::Migration),
            entry("pool spare disk spare", "two", Report::Contradiction),
        ]);
        let migration = StorageReport::from_iter([
            entry("pool system disk target", "one", Report::Missing),
            entry("pool spare disk spare", "two", Report::Migration),
        ]);

        let verdicts = [contradiction.verdict(), migration.verdict()];

        assert_eq!(
            verdicts,
            [ReportVerdict::Contradiction, ReportVerdict::Migration]
        );
    }

    #[test]
    fn a_locked_layer_outranks_a_migration() {
        let storage_report = StorageReport::from_iter([
            entry("unlocking system.vault", "one", Report::Locked),
            entry("pool spare disk spare", "two", Report::Migration),
        ]);

        let verdict = storage_report.verdict();

        assert_eq!(verdict, ReportVerdict::Lock);
    }

    #[test]
    fn the_report_names_every_contradicting_disk_once_in_the_order_of_the_walk() {
        let storage_report = StorageReport::from_iter([
            entry("pool spare disk spare", "two", Report::Contradiction),
            entry("file system spare.archive", "two", Report::Contradiction),
            entry("pool system disk target", "one", Report::Contradiction),
            entry("file system system.root", "one", Report::Present),
        ]);

        let serials = storage_report.contradicting_serials();

        assert_eq!(serials, vec![Serial::from("two"), Serial::from("one")]);
    }

    #[test]
    fn the_report_names_every_disk_it_overwrites_with_consent() {
        let storage_report = StorageReport::from_iter([
            entry("pool system disk target", "one", Report::Overwrite),
            entry("file system system.root", "one", Report::Missing),
        ]);

        let serials = storage_report.overwritten_serials();

        assert_eq!(serials, vec![Serial::from("one")]);
    }
}
