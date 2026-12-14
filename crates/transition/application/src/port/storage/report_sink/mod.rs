use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_loss::loss::Loss;
use transition_core_storage_report::report_entry::ReportEntry;

pub trait ReportSink: DrivenPort {
    fn record_entry(&self, entry: &ReportEntry);

    fn record_loss(&self, loss: &Loss);

    fn record_line(&self, text: &str);
}
