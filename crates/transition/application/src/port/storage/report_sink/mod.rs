use domain_driven_design_application::port::DrivenPort;

use crate::storage::loss::Loss;
use crate::storage::report::report_entry::ReportEntry;

pub trait ReportSink: DrivenPort {
    fn record_entry(&self, entry: &ReportEntry);

    fn record_loss(&self, loss: &Loss);

    fn record_line(&self, text: &str);
}
