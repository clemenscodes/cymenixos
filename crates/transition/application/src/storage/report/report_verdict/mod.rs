use transition_core_storage_report::report_verdict;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum ReportVerdict {
    Agreement,
    Change,
    Migration,
    Contradiction,
    Lock,
}

impl From<report_verdict::ReportVerdict> for ReportVerdict {
    fn from(report_verdict: report_verdict::ReportVerdict) -> Self {
        match report_verdict {
            report_verdict::ReportVerdict::Agreement => Self::Agreement,
            report_verdict::ReportVerdict::Change => Self::Change,
            report_verdict::ReportVerdict::Migration => Self::Migration,
            report_verdict::ReportVerdict::Contradiction => Self::Contradiction,
            report_verdict::ReportVerdict::Lock => Self::Lock,
        }
    }
}
