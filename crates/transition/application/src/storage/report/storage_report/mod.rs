use transition_core_storage_report::storage_report;

use crate::storage::declaration::serial::Serial;
use crate::storage::report::report_entry::ReportEntry;
use crate::storage::report::report_verdict::ReportVerdict;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct StorageReport {
    entries: Vec<ReportEntry>,
}

impl FromIterator<ReportEntry> for StorageReport {
    fn from_iter<EntriesType: IntoIterator<Item = ReportEntry>>(
        entry_sequence: EntriesType,
    ) -> Self {
        let entries = entry_sequence.into_iter().collect();
        Self { entries }
    }
}

impl From<&StorageReport> for storage_report::StorageReport {
    fn from(storage_report: &StorageReport) -> Self {
        storage_report
            .entries
            .iter()
            .cloned()
            .map(Into::into)
            .collect()
    }
}

impl StorageReport {
    #[must_use]
    pub fn entries(&self) -> &[ReportEntry] {
        &self.entries
    }

    #[must_use]
    pub fn verdict(&self) -> ReportVerdict {
        let storage_report = storage_report::StorageReport::from(self);
        ReportVerdict::from(storage_report.verdict())
    }

    #[must_use]
    pub fn contradicting_serials(&self) -> Vec<Serial> {
        let storage_report = storage_report::StorageReport::from(self);
        let serials = storage_report.contradicting_serials();
        serials.into_iter().map(Serial::from).collect()
    }

    #[must_use]
    pub fn overwritten_serials(&self) -> Vec<Serial> {
        let storage_report = storage_report::StorageReport::from(self);
        let serials = storage_report.overwritten_serials();
        serials.into_iter().map(Serial::from).collect()
    }
}
