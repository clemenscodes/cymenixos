use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_layer::consent::Consent;
use transition_core_storage_loss::loss::Loss;
use transition_core_storage_plan::storage_plan::StoragePlan;

pub trait ConsentSource: DrivenPort {
    type Error: core::error::Error;

    fn try_request_consent(&self, loss: &Loss) -> Result<Consent, Self::Error>;

    fn try_request_confirmation(&self, plan: &StoragePlan) -> Result<Consent, Self::Error>;
}
