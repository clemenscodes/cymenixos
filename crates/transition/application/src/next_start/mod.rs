pub mod next_start_outcome;
pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::machine_update::update_error;
use crate::machine_update::update_phase::UpdatePhase;
use crate::port::privilege_elevation::ElevatedSelection;
use crate::port::privilege_elevation::Privilege;
use crate::port::privilege_elevation::PrivilegeElevation;
use crate::transition::Transition;
use next_start_outcome::NextStartOutcome;
use parts::NextStartParts;

pub struct NextStart<C: Composition> {
    transition: Transition<C>,
    privilege_elevation: C::PrivilegeElevation,
}

impl<C: Composition> From<NextStartParts<C>> for NextStart<C> {
    fn from(parts: NextStartParts<C>) -> Self {
        let NextStartParts {
            transition,
            privilege_elevation,
        } = parts;
        Self {
            transition,
            privilege_elevation,
        }
    }
}

impl<C: Composition> NextStart<C> {
    pub fn try_select(
        &self,
        flavor: &str,
        maybe_ordinal: Option<usize>,
    ) -> Result<NextStartOutcome, Error> {
        let privilege = self
            .privilege_elevation
            .try_read_privilege()
            .map_err(|error| update_error(UpdatePhase::Elevation, &error))?;
        match privilege {
            Privilege::Root => {
                let entry = self.transition.try_select_next(flavor, maybe_ordinal)?;
                Ok(NextStartOutcome::Selection { entry })
            }
            Privilege::Account => {
                let selection = ElevatedSelection {
                    flavor: flavor.to_owned(),
                    ordinal: maybe_ordinal,
                };
                let status = self
                    .privilege_elevation
                    .try_elevate_selection(&selection)
                    .map_err(|error| update_error(UpdatePhase::Elevation, &error))?;
                Ok(NextStartOutcome::Elevation { status })
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::privilege_elevation::PrivilegeElevationFixture;
    use crate::fixture::record_reader::RecordReaderFixture;
    use crate::fixture::transition_factory;
    use crate::port::privilege_elevation::TransitionStatus;

    fn next_start_factory(privilege: Privilege) -> NextStart<CompositionFixture> {
        let mut privilege_elevation = PrivilegeElevationFixture::from(TransitionStatus::Success);
        privilege_elevation.insert_privilege(privilege);
        NextStart::from(NextStartParts {
            transition: transition_factory(RecordReaderFixture::default()),
            privilege_elevation,
        })
    }

    #[test]
    fn an_account_selects_the_next_start_through_the_elevation_with_its_flavor_and_generation() {
        let next_start = next_start_factory(Privilege::Account);

        let outcome = next_start.try_select("eac", Some(3));

        let selection = ElevatedSelection {
            flavor: "eac".to_owned(),
            ordinal: Some(3),
        };
        let status = TransitionStatus::Success;
        assert_eq!(outcome, Ok(NextStartOutcome::Elevation { status }));
        assert_eq!(next_start.privilege_elevation.selections(), vec![selection]);
    }

    #[test]
    fn root_selects_the_next_start_itself_and_elevates_nothing() {
        let next_start = next_start_factory(Privilege::Root);

        let outcome = next_start.try_select("eac", Some(3));

        let absence = Error::GenerationAbsence {
            ordinal: 3,
            generation_count: 0,
        };
        assert_eq!(outcome, Err(absence));
        assert_eq!(next_start.privilege_elevation.selections(), Vec::new());
    }
}
