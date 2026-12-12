pub mod parts;

use plan_core_plan::argument::Argument;
use plan_core_plan::invocation::Invocation;
use plan_core_plan::plan::Plan;
use plan_core_plan::retry::decision::Decision;
use plan_core_plan::step::Step;

use crate::Error;
use crate::command::Command;
use crate::command::parts::CommandParts;
use crate::command::variable::CommandVariable;
use crate::composition::Composition;
use crate::conclusion::Conclusion;
use crate::kernel_parameters::KernelParameters;
use crate::port::clock::Clock;
use crate::port::error_report::ErrorReport;
use crate::port::kernel_parameter_reader::KernelParameterReader;
use crate::port::pause::Pause;
use crate::port::plan_source::PlanSource;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::program_runner::ProgramRunner;
use crate::program_outcome::ProgramOutcome;
use parts::ConductorParts;

const ORDER_SUBJECT: &str = "order";
const HANDOFF_SUBJECT: &str = "handoff";
const RESCUE_SUBJECT: &str = "rescue";

pub struct Conductor<C: Composition> {
    program_runner: C::ProgramRunner,
    process_replacement: C::ProcessReplacement,
    error_report: C::ErrorReport,
    kernel_parameter_reader: C::KernelParameterReader,
    pause: C::Pause,
    clock: C::Clock,
    plan_source: C::PlanSource,
}

impl<C: Composition> From<ConductorParts<C>> for Conductor<C> {
    fn from(parts: ConductorParts<C>) -> Self {
        let ConductorParts {
            program_runner,
            process_replacement,
            error_report,
            kernel_parameter_reader,
            pause,
            clock,
            plan_source,
        } = parts;
        Self {
            program_runner,
            process_replacement,
            error_report,
            kernel_parameter_reader,
            pause,
            clock,
            plan_source,
        }
    }
}

impl<C: Composition> Conductor<C> {
    pub fn try_conduct_plan(&self) -> Result<Conclusion, Error> {
        let plan = self
            .plan_source
            .try_read_plan()
            .map_err(|error| Error::PlanSource {
                description: error.to_string(),
            })?;
        let maybe_rescue = plan.maybe_rescue();
        let ordered_steps = match plan.try_order_steps() {
            Ok(ordered_steps) => ordered_steps,
            Err(error) => {
                let order_error = Error::PlanOrder {
                    description: error.to_string(),
                };
                let status_text = order_error.to_string();
                return self.try_rescue(maybe_rescue, ORDER_SUBJECT, &status_text, order_error);
            }
        };
        for step in ordered_steps {
            let step_name = step.name().to_string();
            let subject_name = format!("step {step_name}");
            let command = match self.try_resolve_command(step.invocation(), &subject_name) {
                Ok(command) => command,
                Err(error) => {
                    let status_text = error.to_string();
                    return self.try_rescue(maybe_rescue, &step_name, &status_text, error);
                }
            };
            let outcome = self.complete_step(step, &command);
            if let ProgramOutcome::Error { status_text } = outcome {
                let step_error = Error::Step {
                    step_name: step_name.clone(),
                    status_text: status_text.clone(),
                };
                return self.try_rescue(maybe_rescue, &step_name, &status_text, step_error);
            }
        }
        self.try_hand_off(&plan)
    }

    fn try_hand_off(&self, plan: &Plan) -> Result<Conclusion, Error> {
        let Some(handoff) = plan.maybe_handoff() else {
            return Ok(Conclusion::Completion);
        };
        let handoff_error = match self.try_resolve_command(handoff, HANDOFF_SUBJECT) {
            Ok(command) => self.replacement_error(&command),
            Err(error) => error,
        };
        let status_text = handoff_error.to_string();
        let maybe_rescue = plan.maybe_rescue();
        self.try_rescue(maybe_rescue, HANDOFF_SUBJECT, &status_text, handoff_error)
    }

    fn try_resolve_command(
        &self,
        invocation: &Invocation,
        subject_name: &str,
    ) -> Result<Command, Error> {
        let need = invocation
            .arguments()
            .iter()
            .any(|argument| matches!(argument, Argument::KernelParameter { .. }));
        let kernel_parameters = if need {
            self.kernel_parameter_reader
                .try_read_kernel_parameters()
                .map_err(|error| Error::KernelParameterRead {
                    description: error.to_string(),
                })?
        } else {
            KernelParameters::default()
        };
        let mut arguments = Vec::new();
        for argument in invocation.arguments() {
            let text = match argument {
                Argument::Text { text } => text.clone(),
                Argument::KernelParameter { parameter_name } => kernel_parameters
                    .maybe_value(parameter_name)
                    .map(str::to_owned)
                    .ok_or_else(|| Error::KernelParameterAbsence {
                        subject_name: subject_name.to_owned(),
                        parameter_name: parameter_name.clone(),
                    })?,
            };
            arguments.push(text);
        }
        let environment = invocation
            .environment()
            .iter()
            .map(CommandVariable::from)
            .collect();
        let program = invocation.program().to_owned();
        let parts = CommandParts {
            program,
            arguments,
            environment,
        };
        Ok(Command::from(parts))
    }

    fn complete_step(&self, step: &Step, command: &Command) -> ProgramOutcome {
        let start_time = self.clock.read_time();
        let mut outcome = self.complete_attempt(command);
        let Some(retry) = step.maybe_retry() else {
            return outcome;
        };
        while outcome != ProgramOutcome::Success {
            let elapsed_time = self.clock.read_time().saturating_sub(start_time);
            match retry.decide_attempt(elapsed_time) {
                Decision::Attempt => {}
                Decision::Expiry => return outcome,
            }
            let interval = retry.interval();
            self.pause.pause(interval);
            outcome = self.complete_attempt(command);
        }
        outcome
    }

    fn complete_attempt(&self, command: &Command) -> ProgramOutcome {
        match self.program_runner.try_complete_program(command) {
            Ok(outcome) => outcome,
            Err(error) => ProgramOutcome::Error {
                status_text: error.to_string(),
            },
        }
    }

    fn try_rescue(
        &self,
        maybe_rescue: Option<&Invocation>,
        subject_name: &str,
        status_text: &str,
        error: Error,
    ) -> Result<Conclusion, Error> {
        let Some(rescue) = maybe_rescue else {
            return Err(error);
        };
        self.error_report.report_error(subject_name, status_text);
        let command = self.try_resolve_command(rescue, RESCUE_SUBJECT)?;
        Err(self.replacement_error(&command))
    }

    fn replacement_error(&self, command: &Command) -> Error {
        let program = command.program().to_owned();
        match self.process_replacement.try_replace_process(command) {
            Ok(never) => match never {},
            Err(error) => Error::Replacement {
                program,
                description: error.to_string(),
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use core::time::Duration;
    use plan_core_plan::retry::Retry;
    use plan_core_plan::retry::parts::RetryParts;
    use plan_core_plan::step::name::Name;
    use plan_core_plan::step::parts::StepParts;

    use crate::fixture;

    #[test]
    fn a_plan_completes_its_steps_in_order_and_hands_off_with_a_parameter_of_the_kernel() {
        let mount = fixture::step_factory("mount", "/bin/mount", &["modules"], None);
        let modules = fixture::step_factory("modules", "/bin/modprobe", &[], None);
        let handoff_argument = Argument::KernelParameter {
            parameter_name: "init".to_owned(),
        };
        let handoff = fixture::invocation_factory("/bin/switch_root", vec![handoff_argument]);
        let plan = fixture::plan_factory(vec![mount, modules], Some(handoff), None);
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let commands = conductor.program_runner.commands();
        let replacements = conductor.process_replacement.replacements();
        assert_eq!(commands, vec!["/bin/modprobe", "/bin/mount"]);
        assert_eq!(
            replacements,
            vec!["/bin/switch_root /nix/store/generation/activation"]
        );
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_plan_without_a_handoff_ends_in_its_completion() {
        let modules = fixture::step_factory("modules", "/bin/modprobe", &[], None);
        let plan = fixture::plan_factory(vec![modules], None, None);
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        assert_eq!(outcome, Ok(Conclusion::Completion));
    }

    #[test]
    fn a_step_that_fails_without_a_rescue_is_a_step_error() {
        let mount = fixture::step_factory("mount", "/bin/mount", &[], None);
        let plan = fixture::plan_factory(vec![mount], None, None);
        let conductor = fixture::conductor_factory(plan, vec!["/bin/mount".to_owned()]);

        let outcome = conductor.try_conduct_plan();

        let expectation = Err(Error::Step {
            step_name: "mount".to_owned(),
            status_text: "exit status: 1".to_owned(),
        });
        assert_eq!(outcome, expectation);
        let reports = conductor.error_report.reports();
        assert_eq!(reports, Vec::<String>::new());
    }

    #[test]
    fn a_step_that_fails_is_reported_and_then_hands_the_process_to_the_rescue() {
        let mount = fixture::step_factory("mount", "/bin/mount", &[], None);
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(vec![mount], None, Some(rescue));
        let conductor = fixture::conductor_factory(plan, vec!["/bin/mount".to_owned()]);

        let outcome = conductor.try_conduct_plan();

        let replacements = conductor.process_replacement.replacements();
        assert_eq!(replacements, vec!["/bin/sh"]);
        let reports = conductor.error_report.reports();
        let counts = conductor.process_replacement.reports_before_replacement();
        assert_eq!(reports, vec!["mount: exit status: 1"]);
        assert_eq!(counts, vec![1]);
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_step_is_retried_within_its_bound_until_it_succeeds() {
        let retry_parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(1),
        };
        let retry = Retry::from(retry_parts);
        let mount = fixture::step_factory("mount", "/bin/mount", &[], Some(retry));
        let plan = fixture::plan_factory(vec![mount], None, None);
        let erroneous_programs = vec!["/bin/mount".to_owned(), "/bin/mount".to_owned()];
        let conductor = fixture::conductor_factory(plan, erroneous_programs);

        let outcome = conductor.try_conduct_plan();

        let pauses = conductor.pause.pauses();
        assert_eq!(pauses.len(), 2);
        assert_eq!(outcome, Ok(Conclusion::Completion));
    }

    #[test]
    fn a_parameter_of_the_kernel_the_command_line_lacks_is_an_error() {
        let argument = Argument::KernelParameter {
            parameter_name: "root".to_owned(),
        };
        let invocation = fixture::invocation_factory("/bin/mount", vec![argument]);
        let parts = StepParts {
            name: Name::from("mount"),
            invocation,
            predecessors: Vec::new(),
            retry: None,
        };
        let mount = Step::from(parts);
        let plan = fixture::plan_factory(vec![mount], None, None);
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let expectation = Err(Error::KernelParameterAbsence {
            subject_name: "step mount".to_owned(),
            parameter_name: "root".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_step_whose_attempts_take_long_ends_at_its_time_bound_and_not_after_its_count_of_intervals()
    {
        let retry_parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(1),
        };
        let retry = Retry::from(retry_parts);
        let mount = fixture::step_factory("mount", "/bin/mount", &[], Some(retry));
        let plan = fixture::plan_factory(vec![mount], None, None);
        let erroneous_programs = vec!["/bin/mount".to_owned(); 20];
        let conductor = fixture::conductor_factory(plan, erroneous_programs);
        conductor
            .clock
            .insert_reading_duration(Duration::from_millis(300));

        let outcome = conductor.try_conduct_plan();

        let commands = conductor.program_runner.commands();
        let expectation = Err(Error::Step {
            step_name: "mount".to_owned(),
            status_text: "exit status: 1".to_owned(),
        });
        assert_eq!(commands.len(), 3);
        assert_eq!(conductor.pause.pauses().len(), 2);
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_step_whose_parameter_of_the_kernel_is_absent_hands_the_process_to_the_rescue() {
        let argument = Argument::KernelParameter {
            parameter_name: "root".to_owned(),
        };
        let invocation = fixture::invocation_factory("/bin/mount", vec![argument]);
        let parts = StepParts {
            name: Name::from("mount"),
            invocation,
            predecessors: Vec::new(),
            retry: None,
        };
        let mount = Step::from(parts);
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(vec![mount], None, Some(rescue));
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let replacements = conductor.process_replacement.replacements();
        let reports = conductor.error_report.reports();
        assert_eq!(replacements, vec!["/bin/sh"]);
        assert_eq!(reports, vec!["mount: step mount: no kernel parameter root"]);
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_handoff_whose_replacement_fails_hands_the_process_to_the_rescue() {
        let modules = fixture::step_factory("modules", "/bin/modprobe", &[], None);
        let handoff = fixture::invocation_factory("/bin/switch_root", Vec::new());
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(vec![modules], Some(handoff), Some(rescue));
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let replacements = conductor.process_replacement.replacements();
        let reports = conductor.error_report.reports();
        assert_eq!(replacements, vec!["/bin/switch_root", "/bin/sh"]);
        assert_eq!(
            reports,
            vec!["handoff: exec /bin/switch_root failed: the fixture replaces no process"]
        );
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_handoff_whose_parameter_of_the_kernel_is_absent_hands_the_process_to_the_rescue() {
        let argument = Argument::KernelParameter {
            parameter_name: "root".to_owned(),
        };
        let handoff = fixture::invocation_factory("/bin/switch_root", vec![argument]);
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(Vec::new(), Some(handoff), Some(rescue));
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let replacements = conductor.process_replacement.replacements();
        let reports = conductor.error_report.reports();
        assert_eq!(replacements, vec!["/bin/sh"]);
        assert_eq!(reports, vec!["handoff: handoff: no kernel parameter root"]);
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_plan_whose_steps_cannot_be_ordered_hands_the_process_to_the_rescue() {
        let mount = fixture::step_factory("mount", "/bin/mount", &["modules"], None);
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(vec![mount], None, Some(rescue));
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let replacements = conductor.process_replacement.replacements();
        let commands = conductor.program_runner.commands();
        assert_eq!(replacements, vec!["/bin/sh"]);
        assert!(commands.is_empty(), "{commands:?}");
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }
}
