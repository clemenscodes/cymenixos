pub mod parts;

use domain_driven_design_application::application_service::ApplicationService;
use domain_driven_design_application::command::SynchronousCommandHandler;
use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::query::SynchronousQueryHandler;

use crate::Error;
use crate::generation::cost::Cost;
use crate::storage::boot_code_request::BootCodeRequest;
use crate::storage::composition::StorageComposition;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::inspection_request::InspectionRequest;
use crate::storage::key_choice::KeyChoice;
use crate::storage::report::report_verdict::ReportVerdict;
use crate::storage::storage_service::StorageService;
use crate::transition::Transition;
use parts::DeploymentParts;

pub struct Deployment<C: StorageComposition> {
    transition: Transition<C>,
    storage: StorageService<C>,
}

impl<C: StorageComposition> Layer for Deployment<C> {
    type Layer = ApplicationLayer;
}

impl<C: StorageComposition> ApplicationService for Deployment<C> {}

impl<C: StorageComposition> From<DeploymentParts<C>> for Deployment<C> {
    fn from(parts: DeploymentParts<C>) -> Self {
        let DeploymentParts {
            transition,
            storage,
        } = parts;
        Self {
            transition,
            storage,
        }
    }
}

impl<C: StorageComposition> Deployment<C> {
    #[must_use]
    pub fn transition(&self) -> &Transition<C> {
        &self.transition
    }

    pub fn try_switch(&self, generation: &str) -> Result<Cost, Error> {
        self.try_renew_boot_code(generation)?;
        self.transition.try_switch(generation)
    }

    pub fn try_boot(&self, generation: &str) -> Result<(), Error> {
        self.try_renew_boot_code(generation)?;
        let cost = self.transition.try_read_change_cost(generation)?;
        if cost >= Cost::Migration {
            self.try_confirm_storage(generation)?;
        }
        self.transition.try_boot(generation)
    }

    fn try_renew_boot_code(&self, generation: &str) -> Result<(), Error> {
        let request = BootCodeRequest {
            generation: generation.to_owned(),
        };
        self.storage.dispatch_command(request)
    }

    fn try_confirm_storage(&self, generation: &str) -> Result<(), Error> {
        let presence = self.storage.try_read_declaration_presence(generation)?;
        if presence == DeclarationPresence::Absence {
            return Ok(());
        }
        let request = InspectionRequest {
            generation: generation.to_owned(),
            key_choice: KeyChoice::default(),
            consents: Vec::new(),
        };
        let storage_report = self.storage.resolve_query(request)?;
        match storage_report.verdict() {
            ReportVerdict::Agreement => Ok(()),
            ReportVerdict::Migration => Err(Error::StorageMigrationPending),
            ReportVerdict::Change | ReportVerdict::Lock => Err(Error::StorageDifference),
            ReportVerdict::Contradiction => {
                let serials = storage_report
                    .contradicting_serials()
                    .iter()
                    .map(ToString::to_string)
                    .collect();
                Err(Error::StorageContradiction { serials })
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::record_reader::RecordReaderFixture;
    use crate::fixture::storage::declaration_factory::boot_tree_declaration_factory;
    use crate::fixture::storage::service_fixture::STORAGE_GENERATION;
    use crate::fixture::storage::service_fixture::ServiceFixture;
    use crate::fixture::storage::service_fixture::ServiceFixtureParts;
    use crate::fixture::storage::world::StorageWorld;
    use crate::fixture::transition_factory;

    fn deployment_factory(
        records: RecordReaderFixture,
        storage: StorageService<CompositionFixture>,
    ) -> Deployment<CompositionFixture> {
        Deployment::from(DeploymentParts {
            transition: transition_factory(records),
            storage,
        })
    }

    fn service_fixture() -> ServiceFixture {
        ServiceFixture::from(ServiceFixtureParts {
            declaration: boot_tree_declaration_factory(),
            table: None,
            world: StorageWorld::default(),
        })
    }

    #[test]
    fn a_switch_renews_the_boot_code_before_it_reads_the_generation() {
        let fixture = service_fixture();
        let deployment = deployment_factory(RecordReaderFixture::default(), fixture.service);

        let outcome = deployment.try_switch(STORAGE_GENERATION);

        let trees = fixture.journal.borrow().trees.clone();
        assert!(outcome.is_err(), "{outcome:?}");
        assert_eq!(
            trees,
            vec![String::from("/nix/store/a-boot-tree into /boot")]
        );
    }

    #[test]
    fn a_boot_renews_the_boot_code_before_it_reads_the_generation() {
        let fixture = service_fixture();
        let deployment = deployment_factory(RecordReaderFixture::default(), fixture.service);

        let outcome = deployment.try_boot(STORAGE_GENERATION);

        let trees = fixture.journal.borrow().trees.clone();
        assert!(outcome.is_err(), "{outcome:?}");
        assert_eq!(
            trees,
            vec![String::from("/nix/store/a-boot-tree into /boot")]
        );
    }
}
