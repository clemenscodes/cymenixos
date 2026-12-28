pub mod approach;
pub mod finding_parts;

use domain_driven_design_application::domain::DomainService;
use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;

use crate::action::Action;
use crate::consent::Consent;
use crate::finding::Finding;
use crate::growth_mode::GrowthMode;
use crate::layer_state::LayerState;
use crate::migration_admission::MigrationAdmission;
use crate::phase::Phase;
use crate::report::Report;
use crate::settlement::Settlement;
use crate::settlement::parts::SettlementParts;
use approach::Approach;
use finding_parts::FindingParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct SettlementRule;

impl Layer for SettlementRule {
    type Layer = DomainLayer;
}

impl DomainService for SettlementRule {}

fn settlement(action: Action, state: LayerState, report: Option<Report>) -> Settlement {
    let parts = SettlementParts {
        action,
        state,
        report,
    };
    Settlement::from(parts)
}

impl SettlementRule {
    #[must_use]
    pub fn decide_approach(self, parent: LayerState, phase: Phase) -> Approach {
        match parent {
            LayerState::Fresh => {
                let fresh_settlement = match phase {
                    Phase::Creation => {
                        settlement(Action::Creation, LayerState::Fresh, Some(Report::Created))
                    }
                    Phase::Inspection | Phase::Migration => {
                        settlement(Action::Inaction, LayerState::Missing, Some(Report::Missing))
                    }
                };
                Approach::Conclusion {
                    settlement: fresh_settlement,
                }
            }
            LayerState::Missing => Approach::Conclusion {
                settlement: settlement(
                    Action::Inaction,
                    LayerState::Missing,
                    Some(Report::Missing),
                ),
            },
            LayerState::Present
            | LayerState::Incomplete
            | LayerState::Growth
            | LayerState::Grown => Approach::Probe,
            LayerState::Contradiction | LayerState::Unknown | LayerState::Locked => {
                Approach::Conclusion {
                    settlement: settlement(Action::Inaction, LayerState::Unknown, None),
                }
            }
        }
    }

    #[must_use]
    pub fn settle_finding(self, parts: FindingParts) -> Settlement {
        let FindingParts {
            parent,
            phase,
            finding,
            consent,
            growth_mode,
            migration_admission,
        } = parts;
        let admitted_finding = Self::admit_migration(finding, migration_admission);
        match admitted_finding {
            Finding::Presence => Self::settle_presence(parent, phase, growth_mode),
            Finding::Migration => match phase {
                Phase::Migration => {
                    settlement(Action::Migration, LayerState::Grown, Some(Report::Migrated))
                }
                Phase::Inspection | Phase::Creation => settlement(
                    Action::Inaction,
                    LayerState::Growth,
                    Some(Report::Migration),
                ),
            },
            Finding::Absence => match phase {
                Phase::Creation => {
                    settlement(Action::Creation, LayerState::Fresh, Some(Report::Created))
                }
                Phase::Inspection | Phase::Migration => {
                    settlement(Action::Inaction, LayerState::Missing, Some(Report::Missing))
                }
            },
            Finding::Incompleteness => match phase {
                Phase::Creation => settlement(
                    Action::Completion,
                    LayerState::Present,
                    Some(Report::Completed),
                ),
                Phase::Inspection | Phase::Migration => settlement(
                    Action::Inaction,
                    LayerState::Incomplete,
                    Some(Report::Incomplete),
                ),
            },
            Finding::Contradiction => match (consent, phase) {
                (Consent::Overwrite, Phase::Creation) => settlement(
                    Action::Overwrite,
                    LayerState::Fresh,
                    Some(Report::Overwritten),
                ),
                (Consent::Overwrite, Phase::Inspection | Phase::Migration) => settlement(
                    Action::Inaction,
                    LayerState::Missing,
                    Some(Report::Overwrite),
                ),
                (Consent::Refusal, Phase::Inspection | Phase::Creation | Phase::Migration) => {
                    settlement(
                        Action::Inaction,
                        LayerState::Contradiction,
                        Some(Report::Contradiction),
                    )
                }
            },
        }
    }

    fn admit_migration(finding: Finding, migration_admission: MigrationAdmission) -> Finding {
        match (finding, migration_admission) {
            (Finding::Migration, MigrationAdmission::Refusal) => Finding::Contradiction,
            (Finding::Migration, MigrationAdmission::Acceptance)
            | (
                Finding::Presence
                | Finding::Absence
                | Finding::Incompleteness
                | Finding::Contradiction,
                MigrationAdmission::Acceptance | MigrationAdmission::Refusal,
            ) => finding,
        }
    }

    fn settle_presence(parent: LayerState, phase: Phase, growth_mode: GrowthMode) -> Settlement {
        let growth_presence = parent == LayerState::Grown && phase == Phase::Migration;
        if !growth_presence {
            return settlement(Action::Inaction, LayerState::Present, Some(Report::Present));
        }
        match growth_mode {
            GrowthMode::Deferral => settlement(Action::Inaction, LayerState::Grown, None),
            GrowthMode::Absence => {
                settlement(Action::Inaction, LayerState::Present, Some(Report::Present))
            }
            GrowthMode::Program => {
                settlement(Action::Growth, LayerState::Grown, Some(Report::Grown))
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn finding_settlement(
        parent: LayerState,
        phase: Phase,
        finding: Finding,
        consent: Consent,
    ) -> Settlement {
        let parts = FindingParts {
            parent,
            phase,
            finding,
            consent,
            growth_mode: GrowthMode::Program,
            migration_admission: MigrationAdmission::Acceptance,
        };
        SettlementRule.settle_finding(parts)
    }

    #[test]
    fn a_migration_the_walk_refuses_is_a_contradiction_in_every_phase() {
        let phases = [Phase::Inspection, Phase::Creation, Phase::Migration];

        let settlements = phases.map(|phase| {
            let parts = FindingParts {
                parent: LayerState::Present,
                phase,
                finding: Finding::Migration,
                consent: Consent::Refusal,
                growth_mode: GrowthMode::Program,
                migration_admission: MigrationAdmission::Refusal,
            };
            SettlementRule.settle_finding(parts)
        });

        let refusal = settlement(
            Action::Inaction,
            LayerState::Contradiction,
            Some(Report::Contradiction),
        );
        assert_eq!(settlements, [refusal; 3]);
    }

    #[test]
    fn a_migration_the_walk_accepts_migrates_while_the_storage_migrates() {
        let parts = FindingParts {
            parent: LayerState::Present,
            phase: Phase::Migration,
            finding: Finding::Migration,
            consent: Consent::Refusal,
            growth_mode: GrowthMode::Program,
            migration_admission: MigrationAdmission::Acceptance,
        };

        let migration = SettlementRule.settle_finding(parts);

        let expectation = settlement(Action::Migration, LayerState::Grown, Some(Report::Migrated));
        assert_eq!(migration, expectation);
    }
    #[test]
    fn a_layer_below_a_fresh_layer_is_created_without_a_probe_while_the_storage_is_created() {
        let approach = SettlementRule.decide_approach(LayerState::Fresh, Phase::Creation);

        let expectation = Approach::Conclusion {
            settlement: settlement(Action::Creation, LayerState::Fresh, Some(Report::Created)),
        };
        assert_eq!(approach, expectation);
    }

    #[test]
    fn a_layer_below_a_fresh_layer_is_missing_while_the_storage_is_inspected() {
        let approach = SettlementRule.decide_approach(LayerState::Fresh, Phase::Inspection);

        let expectation = Approach::Conclusion {
            settlement: settlement(Action::Inaction, LayerState::Missing, Some(Report::Missing)),
        };
        assert_eq!(approach, expectation);
    }

    #[test]
    fn a_layer_below_an_existing_layer_is_probed() {
        let parents = [
            LayerState::Present,
            LayerState::Incomplete,
            LayerState::Growth,
            LayerState::Grown,
        ];

        let approaches =
            parents.map(|parent| SettlementRule.decide_approach(parent, Phase::Creation));

        assert_eq!(approaches, [Approach::Probe; 4]);
    }

    #[test]
    fn a_layer_below_a_contradiction_is_unknown_and_reported_by_nothing() {
        let approach = SettlementRule.decide_approach(LayerState::Contradiction, Phase::Creation);

        let expectation = Approach::Conclusion {
            settlement: settlement(Action::Inaction, LayerState::Unknown, None),
        };
        assert_eq!(approach, expectation);
    }

    #[test]
    fn a_missing_parent_leaves_the_layer_missing() {
        let approach = SettlementRule.decide_approach(LayerState::Missing, Phase::Creation);

        let expectation = Approach::Conclusion {
            settlement: settlement(Action::Inaction, LayerState::Missing, Some(Report::Missing)),
        };
        assert_eq!(approach, expectation);
    }

    #[test]
    fn a_contradiction_without_consent_is_never_overwritten_in_any_phase() {
        let phases = [Phase::Inspection, Phase::Creation, Phase::Migration];

        let settlements = phases.map(|phase| {
            finding_settlement(
                LayerState::Present,
                phase,
                Finding::Contradiction,
                Consent::Refusal,
            )
        });

        let refusal = settlement(
            Action::Inaction,
            LayerState::Contradiction,
            Some(Report::Contradiction),
        );
        assert_eq!(settlements, [refusal; 3]);
    }

    #[test]
    fn a_contradiction_with_consent_is_overwritten_only_while_the_storage_is_created() {
        let inspection = finding_settlement(
            LayerState::Present,
            Phase::Inspection,
            Finding::Contradiction,
            Consent::Overwrite,
        );

        let creation = finding_settlement(
            LayerState::Present,
            Phase::Creation,
            Finding::Contradiction,
            Consent::Overwrite,
        );

        let planned = settlement(
            Action::Inaction,
            LayerState::Missing,
            Some(Report::Overwrite),
        );
        let done = settlement(
            Action::Overwrite,
            LayerState::Fresh,
            Some(Report::Overwritten),
        );
        assert_eq!(inspection, planned);
        assert_eq!(creation, done);
    }

    #[test]
    fn an_absent_layer_is_created_only_while_the_storage_is_created() {
        let inspection = finding_settlement(
            LayerState::Present,
            Phase::Inspection,
            Finding::Absence,
            Consent::Refusal,
        );

        let creation = finding_settlement(
            LayerState::Present,
            Phase::Creation,
            Finding::Absence,
            Consent::Refusal,
        );

        let missing = settlement(Action::Inaction, LayerState::Missing, Some(Report::Missing));
        let created = settlement(Action::Creation, LayerState::Fresh, Some(Report::Created));
        assert_eq!(inspection, missing);
        assert_eq!(creation, created);
    }

    #[test]
    fn an_incomplete_layer_is_completed_while_the_storage_is_created() {
        let creation = finding_settlement(
            LayerState::Present,
            Phase::Creation,
            Finding::Incompleteness,
            Consent::Refusal,
        );

        let expectation = settlement(
            Action::Completion,
            LayerState::Present,
            Some(Report::Completed),
        );
        assert_eq!(creation, expectation);
    }

    #[test]
    fn a_migration_is_performed_only_while_the_storage_migrates() {
        let creation = finding_settlement(
            LayerState::Present,
            Phase::Creation,
            Finding::Migration,
            Consent::Refusal,
        );

        let migration = finding_settlement(
            LayerState::Present,
            Phase::Migration,
            Finding::Migration,
            Consent::Refusal,
        );

        let pending = settlement(
            Action::Inaction,
            LayerState::Growth,
            Some(Report::Migration),
        );
        let migrated = settlement(Action::Migration, LayerState::Grown, Some(Report::Migrated));
        assert_eq!(creation, pending);
        assert_eq!(migration, migrated);
    }

    #[test]
    fn a_present_layer_below_a_grown_layer_follows_its_growth_mode_while_the_storage_migrates() {
        let modes = [
            GrowthMode::Program,
            GrowthMode::Deferral,
            GrowthMode::Absence,
        ];

        let settlements = modes.map(|growth_mode| {
            let parts = FindingParts {
                parent: LayerState::Grown,
                phase: Phase::Migration,
                finding: Finding::Presence,
                consent: Consent::Refusal,
                growth_mode,
                migration_admission: MigrationAdmission::Acceptance,
            };
            SettlementRule.settle_finding(parts)
        });

        let expectation = [
            settlement(Action::Growth, LayerState::Grown, Some(Report::Grown)),
            settlement(Action::Inaction, LayerState::Grown, None),
            settlement(Action::Inaction, LayerState::Present, Some(Report::Present)),
        ];
        assert_eq!(settlements, expectation);
    }

    #[test]
    fn a_present_layer_below_a_grown_layer_stays_present_outside_a_migration() {
        let settlement_outcome = finding_settlement(
            LayerState::Grown,
            Phase::Creation,
            Finding::Presence,
            Consent::Refusal,
        );

        let expectation = settlement(Action::Inaction, LayerState::Present, Some(Report::Present));
        assert_eq!(settlement_outcome, expectation);
    }
}
