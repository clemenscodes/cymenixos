pub mod parts;

use core::fmt;

use transition_core_storage_report::report_entry;

use crate::storage::declaration::serial::Serial;
use crate::storage::layer::report::Report;
use crate::storage::report::subject::Subject;
use parts::ReportEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReportEntry {
    subject: Subject,
    serial: Serial,
    report: Report,
}

impl From<ReportEntryParts> for ReportEntry {
    fn from(parts: ReportEntryParts) -> Self {
        let ReportEntryParts {
            subject,
            serial,
            report,
        } = parts;
        Self {
            subject,
            serial,
            report,
        }
    }
}

impl ReportEntry {
    #[must_use]
    pub fn subject(&self) -> &Subject {
        &self.subject
    }

    #[must_use]
    pub fn serial(&self) -> &Serial {
        &self.serial
    }

    #[must_use]
    pub fn report(&self) -> Report {
        self.report
    }
}

impl fmt::Display for ReportEntry {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{} {}", self.report, self.subject)
    }
}

impl From<ReportEntry> for report_entry::ReportEntry {
    fn from(report_entry: ReportEntry) -> Self {
        let ReportEntry {
            subject,
            serial,
            report,
        } = report_entry;
        Self::from(report_entry::parts::ReportEntryParts {
            subject: subject.into(),
            serial: serial.into(),
            report: report.into(),
        })
    }
}

impl From<report_entry::ReportEntry> for ReportEntry {
    fn from(report_entry: report_entry::ReportEntry) -> Self {
        let report_entry::parts::ReportEntryParts {
            subject,
            serial,
            report,
        } = report_entry.into();
        Self {
            subject: subject.into(),
            serial: serial.into(),
            report: report.into(),
        }
    }
}
