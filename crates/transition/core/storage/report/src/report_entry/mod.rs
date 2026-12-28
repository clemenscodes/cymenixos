pub mod parts;

use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_layer::report::Report;

use crate::serial::Serial;
use crate::subject::Subject;
use parts::ReportEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReportEntry {
    subject: Subject,
    serial: Serial,
    report: Report,
}

impl Layer for ReportEntry {
    type Layer = DomainLayer;
}

impl ValueObject for ReportEntry {}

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

impl From<ReportEntry> for ReportEntryParts {
    fn from(report_entry: ReportEntry) -> Self {
        let ReportEntry {
            subject,
            serial,
            report,
        } = report_entry;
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

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn an_entry_reads_as_its_report_and_its_subject() {
        let parts = ReportEntryParts {
            subject: Subject::from("pool system disk target"),
            serial: Serial::from("S6B0NL0W000001"),
            report: Report::Created,
        };

        let entry = ReportEntry::from(parts);

        assert_eq!(entry.to_string(), "created pool system disk target");
        assert_eq!(entry.report(), Report::Created);
    }
}
