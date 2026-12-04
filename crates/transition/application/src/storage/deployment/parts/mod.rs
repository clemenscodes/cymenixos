use crate::storage::composition::StorageComposition;
use crate::storage::storage_service::StorageService;
use crate::transition::Transition;

pub struct DeploymentParts<C: StorageComposition> {
    pub transition: Transition<C>,
    pub storage: StorageService<C>,
}
