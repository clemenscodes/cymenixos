use std::collections::BTreeMap;
use std::collections::BTreeSet;

use crate::Error;
use crate::invocation::Invocation;
use crate::step::Step;
use crate::step::name::Name;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Plan {
    steps: Vec<Step>,
    handoff: Option<Invocation>,
    rescue: Option<Invocation>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlanParts {
    pub steps: Vec<Step>,
    pub handoff: Option<Invocation>,
    pub rescue: Option<Invocation>,
}

impl From<PlanParts> for Plan {
    fn from(parts: PlanParts) -> Self {
        let PlanParts {
            steps,
            handoff,
            rescue,
        } = parts;
        Self {
            steps,
            handoff,
            rescue,
        }
    }
}

impl Plan {
    #[must_use]
    pub fn steps(&self) -> &[Step] {
        &self.steps
    }

    #[must_use]
    pub fn maybe_handoff(&self) -> Option<&Invocation> {
        self.handoff.as_ref()
    }

    #[must_use]
    pub fn maybe_rescue(&self) -> Option<&Invocation> {
        self.rescue.as_ref()
    }

    pub fn try_order_steps(&self) -> Result<Vec<&Step>, Error> {
        let mut known_names: BTreeSet<&Name> = BTreeSet::new();
        for step in &self.steps {
            let step_name = step.name();
            let novelty = known_names.insert(step_name);
            if !novelty {
                let duplicate_name = step_name.to_string();
                return Err(Error::StepDuplicate {
                    step_name: duplicate_name,
                });
            }
        }
        for step in &self.steps {
            for predecessor in step.predecessors() {
                let presence = known_names.contains(predecessor);
                if !presence {
                    let step_name = step.name().to_string();
                    let predecessor_name = predecessor.to_string();
                    return Err(Error::PredecessorAbsence {
                        step_name,
                        predecessor_name,
                    });
                }
            }
        }
        let mut placements: BTreeMap<&Name, &Step> = BTreeMap::new();
        let mut ordered_steps: Vec<&Step> = Vec::new();
        loop {
            let placed_count = ordered_steps.len();
            for step in &self.steps {
                let step_name = step.name();
                let placement = placements.contains_key(step_name);
                let readiness = step
                    .predecessors()
                    .iter()
                    .all(|predecessor| placements.contains_key(predecessor));
                if !placement && readiness {
                    placements.insert(step_name, step);
                    ordered_steps.push(step);
                }
            }
            let ordered_count = ordered_steps.len();
            let step_count = self.steps.len();
            if ordered_count == step_count {
                return Ok(ordered_steps);
            }
            if ordered_count == placed_count {
                let step_names = self
                    .steps
                    .iter()
                    .filter(|step| !placements.contains_key(step.name()))
                    .map(|step| step.name().to_string())
                    .collect();
                return Err(Error::Cycle { step_names });
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::invocation::InvocationParts;
    use crate::step::StepParts;

    mod fixture {
        use super::*;

        pub fn step_factory(name: &str, predecessors: &[&str]) -> Step {
            let invocation_parts = InvocationParts {
                program: "/bin/true".to_owned(),
                arguments: Vec::new(),
                environment: Vec::new(),
            };
            let invocation = Invocation::from(invocation_parts);
            let predecessor_names = predecessors.iter().map(|text| Name::from(*text)).collect();
            let step_name = Name::from(name);
            let parts = StepParts {
                name: step_name,
                invocation,
                predecessors: predecessor_names,
                retry: None,
            };
            Step::from(parts)
        }

        pub fn plan_factory(steps: Vec<Step>) -> Plan {
            let parts = PlanParts {
                steps,
                handoff: None,
                rescue: None,
            };
            Plan::from(parts)
        }
    }

    #[test]
    fn a_step_follows_its_predecessors_whatever_their_order_in_the_plan() {
        let mount = fixture::step_factory("mount", &["modules"]);
        let modules = fixture::step_factory("modules", &[]);
        let plan = fixture::plan_factory(vec![mount, modules]);

        let ordered_steps = plan.try_order_steps();

        let ordered_names: Vec<String> = ordered_steps
            .iter()
            .flatten()
            .map(|step| step.name().to_string())
            .collect();
        assert_eq!(ordered_names, vec!["modules", "mount"]);
    }

    #[test]
    fn a_step_named_twice_is_an_error() {
        let first = fixture::step_factory("mount", &[]);
        let second = fixture::step_factory("mount", &[]);
        let plan = fixture::plan_factory(vec![first, second]);

        let outcome = plan.try_order_steps();

        let expectation = Err(Error::StepDuplicate {
            step_name: "mount".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_predecessor_no_step_names_is_an_error() {
        let mount = fixture::step_factory("mount", &["unlock"]);
        let plan = fixture::plan_factory(vec![mount]);

        let outcome = plan.try_order_steps();

        let expectation = Err(Error::PredecessorAbsence {
            step_name: "mount".to_owned(),
            predecessor_name: "unlock".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn steps_that_follow_each_other_are_a_cycle() {
        let alpha = fixture::step_factory("alpha", &["beta"]);
        let beta = fixture::step_factory("beta", &["alpha"]);
        let gamma = fixture::step_factory("gamma", &[]);
        let plan = fixture::plan_factory(vec![alpha, beta, gamma]);

        let outcome = plan.try_order_steps();

        let expectation = Err(Error::Cycle {
            step_names: vec!["alpha".to_owned(), "beta".to_owned()],
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_plan_yields_its_handoff_and_its_rescue() {
        let plan = fixture::plan_factory(Vec::new());

        let handoff = plan.maybe_handoff();
        let rescue = plan.maybe_rescue();

        assert_eq!(handoff, None);
        assert_eq!(rescue, None);
    }
}
