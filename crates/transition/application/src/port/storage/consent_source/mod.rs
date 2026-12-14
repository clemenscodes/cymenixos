use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_layer::consent::Consent;
use transition_core_storage_loss::loss::Loss;
use transition_core_storage_report::storage_report::StorageReport;

pub trait ConsentSource: DrivenPort {
    type Error: core::error::Error;

    fn try_request_consent(&self, loss: &Loss) -> Result<Consent, Self::Error>;

    fn try_request_confirmation(
        &self,
        storage_report: &StorageReport,
    ) -> Result<Consent, Self::Error>;
}
