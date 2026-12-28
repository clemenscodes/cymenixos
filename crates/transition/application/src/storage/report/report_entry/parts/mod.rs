use crate::storage::declaration::serial::Serial;
use crate::storage::layer::report::Report;
use crate::storage::report::subject::Subject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReportEntryParts {
    pub subject: Subject,
    pub serial: Serial,
    pub report: Report,
}
