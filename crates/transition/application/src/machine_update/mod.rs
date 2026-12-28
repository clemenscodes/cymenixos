pub mod parts;
pub mod update_phase;

use core::fmt;

use crate::Error;
use crate::composition::Composition;
use crate::current::generation::CurrentGeneration;
use crate::error::state_error;
use crate::flavor::generation::FlavorGeneration;
use crate::port::generation_comparison::GenerationComparison;
use crate::port::package_store::ConfigurationRequest;
use crate::port::package_store::PackageStore;
use crate::port::privilege_elevation::ElevatedSelection;
use crate::port::privilege_elevation::ElevatedTransition;
use crate::port::privilege_elevation::Privilege;
use crate::port::privilege_elevation::PrivilegeElevation;
use crate::port::privilege_elevation::TransitionKind;
use crate::port::privilege_elevation::TransitionStatus;
use crate::port::state_store::StateStore;
use parts::MachineUpdateParts;
use update_phase::UpdatePhase;

const ROOT_REFUSAL: &str = "refused as root, run without elevated privileges";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct UpdateRequest {
    pub configuration: ConfigurationRequest,
    pub transition_kind: TransitionKind,
}

pub struct MachineUpdate<C: Composition> {
    package_store: C::PackageStore,
    state_store: C::StateStore,
    generation_comparison: C::GenerationComparison,
    privilege_elevation: C::PrivilegeElevation,
}

impl<C: Composition> From<MachineUpdateParts<C>> for MachineUpdate<C> {
    fn from(parts: MachineUpdateParts<C>) -> Self {
        let MachineUpdateParts {
            package_store,
            state_store,
            generation_comparison,
            privilege_elevation,
        } = parts;
        Self {
            package_store,
            state_store,
            generation_comparison,
            privilege_elevation,
        }
    }
}

fn update_error(phase: UpdatePhase, description: &impl fmt::Display) -> Error {
    Error::MachineUpdate {
        phase,
        description: description.to_string(),
    }
}

impl<C: Composition> MachineUpdate<C> {
    pub fn try_update_machine(&self, request: &UpdateRequest) -> Result<TransitionStatus, Error> {
        let UpdateRequest {
            configuration,
            transition_kind,
        } = request;
        let privilege = self
            .privilege_elevation
            .try_read_privilege()
            .map_err(|error| update_error(UpdatePhase::Elevation, &error))?;
        match privilege {
            Privilege::Root => {
                return Err(update_error(UpdatePhase::Realisation, &ROOT_REFUSAL));
            }
            Privilege::Account => {}
        }
        let generation = self
            .package_store
            .try_realise_configuration(configuration)
            .map_err(|error| update_error(UpdatePhase::Realisation, &error))?;
        self.try_compare_current_generation(&generation)?;
        let transition = ElevatedTransition {
            kind: *transition_kind,
            generation,
        };
        self.privilege_elevation
            .try_elevate_transition(&transition)
            .map_err(|error| update_error(UpdatePhase::Elevation, &error))
    }

    pub fn try_read_privilege(&self) -> Result<Privilege, Error> {
        self.privilege_elevation
            .try_read_privilege()
            .map_err(|error| update_error(UpdatePhase::Elevation, &error))
    }

    pub fn try_elevate_selection(
        &self,
        selection: &ElevatedSelection,
    ) -> Result<TransitionStatus, Error> {
        self.privilege_elevation
            .try_elevate_selection(selection)
            .map_err(|error| update_error(UpdatePhase::Elevation, &error))
    }

    fn try_compare_current_generation(&self, next_generation: &str) -> Result<(), Error> {
        let current = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        let CurrentGeneration::Presence { path } = current else {
            return Ok(());
        };
        let flavor_generation = FlavorGeneration::try_from(path.as_str())?;
        let current_generation = flavor_generation.machine_generation();
        self.generation_comparison
            .try_compare_generations(current_generation, next_generation)
            .map_err(|error| update_error(UpdatePhase::Comparison, &error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::generation_comparison::GenerationComparisonFixture;
    use crate::fixture::package_store::PackageStoreFixture;
    use crate::fixture::privilege_elevation::PrivilegeElevationFixture;
    use crate::fixture::state_store::StateStoreFixture;
    use crate::port::package_store::ConfigurationOutput;

    const NEXT_GENERATION: &str = "/nix/store/b-generation";

    fn update_factory(
        status: TransitionStatus,
        current_generation: Option<&str>,
    ) -> MachineUpdate<CompositionFixture> {
        let mut package_store = PackageStoreFixture::default();
        package_store.insert_configuration("/home/alice/machine", NEXT_GENERATION);
        let state_store = StateStoreFixture::default();
        if let Some(path) = current_generation {
            state_store.insert_current_generation(path);
        }
        MachineUpdate::from(MachineUpdateParts {
            package_store,
            state_store,
            generation_comparison: GenerationComparisonFixture::default(),
            privilege_elevation: PrivilegeElevationFixture::from(status),
        })
    }

    fn request_factory(transition_kind: TransitionKind) -> UpdateRequest {
        UpdateRequest {
            configuration: ConfigurationRequest {
                location: Some("/home/alice/machine".to_owned()),
                build_arguments: vec!["--show-trace".to_owned()],
                output: ConfigurationOutput::Generation,
            },
            transition_kind,
        }
    }

    #[test]
    fn an_account_selects_the_next_start_through_the_elevation_with_its_flavor_and_generation() {
        let update = update_factory(TransitionStatus::Success, None);
        let selection = ElevatedSelection {
            flavor: "eac".to_owned(),
            ordinal: Some(3),
        };

        let privilege = update.try_read_privilege();
        let status = update.try_elevate_selection(&selection);

        let selections = update.privilege_elevation.selections();
        assert_eq!(privilege, Ok(Privilege::Account));
        assert_eq!(status, Ok(TransitionStatus::Success));
        assert_eq!(selections, vec![selection]);
    }

    #[test]
    fn an_update_realises_the_configuration_compares_it_and_switches_with_privilege() {
        let update = update_factory(
            TransitionStatus::Success,
            Some("/nix/store/a-generation/flavors/desktop"),
        );
        let request = request_factory(TransitionKind::Switch);

        let outcome = update.try_update_machine(&request);

        assert_eq!(outcome, Ok(TransitionStatus::Success));
        assert_eq!(
            update.package_store.configurations(),
            vec![request.configuration.clone()]
        );
        assert_eq!(
            update.generation_comparison.comparisons(),
            vec![(
                "/nix/store/a-generation".to_owned(),
                NEXT_GENERATION.to_owned()
            )]
        );
        assert_eq!(
            update.privilege_elevation.transitions(),
            vec![ElevatedTransition {
                kind: TransitionKind::Switch,
                generation: NEXT_GENERATION.to_owned(),
            }]
        );
    }

    #[test]
    fn an_update_of_a_machine_without_a_current_generation_compares_nothing() {
        let update = update_factory(TransitionStatus::Success, None);
        let request = request_factory(TransitionKind::Boot);

        let outcome = update.try_update_machine(&request);

        assert_eq!(outcome, Ok(TransitionStatus::Success));
        assert_eq!(update.generation_comparison.comparisons(), Vec::new());
        assert_eq!(
            update.privilege_elevation.transitions(),
            vec![ElevatedTransition {
                kind: TransitionKind::Boot,
                generation: NEXT_GENERATION.to_owned(),
            }]
        );
    }

    #[test]
    fn an_update_retains_the_status_of_a_refused_transition() {
        let refusal = TransitionStatus::Refusal { status: 3 };
        let update = update_factory(refusal, None);
        let request = request_factory(TransitionKind::Switch);

        let outcome = update.try_update_machine(&request);

        assert_eq!(outcome, Ok(refusal));
    }

    #[test]
    fn an_update_whose_configuration_does_not_realise_elevates_nothing() {
        let update = update_factory(TransitionStatus::Success, None);
        let mut request = request_factory(TransitionKind::Switch);
        request.configuration.location = Some("/home/alice/elsewhere".to_owned());

        let outcome = update.try_update_machine(&request);

        assert!(matches!(
            outcome,
            Err(Error::MachineUpdate {
                phase: UpdatePhase::Realisation,
                ..
            })
        ));
        assert_eq!(update.privilege_elevation.transitions(), Vec::new());
    }

    #[test]
    fn an_update_as_root_builds_nothing_and_elevates_nothing() {
        let mut update = update_factory(TransitionStatus::Success, None);
        update.privilege_elevation.insert_privilege(Privilege::Root);
        let request = request_factory(TransitionKind::Switch);

        let outcome = update.try_update_machine(&request);

        assert!(matches!(
            outcome,
            Err(Error::MachineUpdate {
                phase: UpdatePhase::Realisation,
                ..
            })
        ));
        assert_eq!(update.package_store.configurations(), Vec::new());
        assert_eq!(update.privilege_elevation.transitions(), Vec::new());
    }
}
