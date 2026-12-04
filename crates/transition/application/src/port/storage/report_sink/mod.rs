use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_loss::loss::Loss;
use transition_core_storage_plan::plan_entry::PlanEntry;

pub trait ReportSink: DrivenPort {
    fn record_entry(&self, entry: &PlanEntry);

    fn record_loss(&self, loss: &Loss);

    fn record_line(&self, text: &str);
}
