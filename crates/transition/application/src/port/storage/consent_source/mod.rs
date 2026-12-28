use domain_driven_design_application::port::DrivenPort;

use crate::storage::layer::consent::Consent;
use crate::storage::loss::Loss;
use crate::storage::report::storage_report::StorageReport;

pub trait ConsentSource: DrivenPort {
    type Error: core::error::Error;

    fn try_request_consent(&self, loss: &Loss) -> Result<Consent, Self::Error>;

    fn try_request_confirmation(
        &self,
        storage_report: &StorageReport,
    ) -> Result<Consent, Self::Error>;
}
