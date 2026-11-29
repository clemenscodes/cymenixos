use plan_core_plan::argument::Argument;
use plan_core_plan::invocation::Invocation;
use plan_core_plan::step::Step;

use crate::Error;
use crate::command::Command;
use crate::command::CommandParts;
use crate::command::CommandVariable;
use crate::composition::Composition;
use crate::conclusion::Conclusion;
use crate::kernel_parameters::KernelParameters;
use crate::port::kernel_parameter_reader::KernelParameterReader;
use crate::port::pause::Pause;
use crate::port::plan_source::PlanSource;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::program_runner::ProgramRunner;
use crate::program_outcome::ProgramOutcome;

pub struct Conductor<C: Composition> {
    program_runner: C::ProgramRunner,
    process_replacement: C::ProcessReplacement,
    kernel_parameter_reader: C::KernelParameterReader,
    pause: C::Pause,
    plan_source: C::PlanSource,
}

pub struct ConductorParts<C: Composition> {
    pub program_runner: C::ProgramRunner,
    pub process_replacement: C::ProcessReplacement,
    pub kernel_parameter_reader: C::KernelParameterReader,
    pub pause: C::Pause,
    pub plan_source: C::PlanSource,
}

impl<C: Composition> From<ConductorParts<C>> for Conductor<C> {
    fn from(parts: ConductorParts<C>) -> Self {
        let ConductorParts {
            program_runner,
            process_replacement,
            kernel_parameter_reader,
            pause,
            plan_source,
        } = parts;
        Self {
            program_runner,
            process_replacement,
            kernel_parameter_reader,
            pause,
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
        let ordered_steps = plan.try_order_steps().map_err(|error| Error::PlanOrder {
            description: error.to_string(),
        })?;
        for step in ordered_steps {
            let step_name = step.name().to_string();
            let command = self.try_resolve_command(step.invocation(), &step_name)?;
            let outcome = self.complete_step(step, &command);
            if let ProgramOutcome::Failure { status_text } = outcome {
                let maybe_rescue = plan.maybe_rescue();
                return self.try_rescue(maybe_rescue, step_name, status_text);
            }
        }
        match plan.maybe_handoff() {
            Some(handoff) => {
                let subject_name = "the handoff".to_owned();
                let command = self.try_resolve_command(handoff, &subject_name)?;
                Err(self.replacement_error(&command))
            }
            None => Ok(Conclusion::Completion),
        }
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
            .map(|variable| CommandVariable {
                name: variable.name().to_owned(),
                value: variable.value().to_owned(),
            })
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
        let attempt_count = step
            .maybe_retry()
            .map_or(1, plan_core_plan::retry::Retry::attempt_count);
        let mut outcome = self.complete_attempt(command);
        let mut attempt = 1;
        while attempt < attempt_count && outcome != ProgramOutcome::Success {
            if let Some(retry) = step.maybe_retry() {
                let interval = retry.interval();
                self.pause.pause(interval);
            }
            outcome = self.complete_attempt(command);
            attempt += 1;
        }
        outcome
    }

    fn complete_attempt(&self, command: &Command) -> ProgramOutcome {
        match self.program_runner.try_complete_program(command) {
            Ok(outcome) => outcome,
            Err(error) => ProgramOutcome::Failure {
                status_text: error.to_string(),
            },
        }
    }

    fn try_rescue(
        &self,
        maybe_rescue: Option<&Invocation>,
        step_name: String,
        status_text: String,
    ) -> Result<Conclusion, Error> {
        match maybe_rescue {
            Some(rescue) => {
                let subject_name = "the rescue".to_owned();
                let command = self.try_resolve_command(rescue, &subject_name)?;
                Err(self.replacement_error(&command))
            }
            None => Err(Error::StepFailure {
                step_name,
                status_text,
            }),
        }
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
    use core::convert::Infallible;
    use core::fmt;
    use core::time::Duration;
    use plan_core_plan::invocation::InvocationParts;
    use plan_core_plan::plan::Plan;
    use plan_core_plan::plan::PlanParts;
    use plan_core_plan::retry::Retry;
    use plan_core_plan::retry::RetryParts;
    use plan_core_plan::step::StepParts;
    use plan_core_plan::step::name::Name;
    use std::sync::Mutex;

    mod fixture {
        use super::*;

        #[derive(Debug)]
        pub struct FixtureError {
            pub description: String,
        }

        impl fmt::Display for FixtureError {
            fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
                formatter.write_str(&self.description)
            }
        }

        impl core::error::Error for FixtureError {}

        pub struct ProgramRunnerFixture {
            pub failures: Mutex<Vec<String>>,
            pub commands: Mutex<Vec<String>>,
        }

        impl ProgramRunner for ProgramRunnerFixture {
            type Error = FixtureError;

            fn try_complete_program(
                &self,
                command: &Command,
            ) -> Result<ProgramOutcome, Self::Error> {
                let line = std::iter::once(command.program())
                    .chain(command.arguments().iter().map(String::as_str))
                    .collect::<Vec<&str>>()
                    .join(" ");
                let mut commands = self.commands.lock().map_err(|error| FixtureError {
                    description: error.to_string(),
                })?;
                commands.push(line);
                let mut failures = self.failures.lock().map_err(|error| FixtureError {
                    description: error.to_string(),
                })?;
                let failure_position = failures
                    .iter()
                    .position(|program| program == command.program());
                match failure_position {
                    Some(position) => {
                        failures.remove(position);
                        Ok(ProgramOutcome::Failure {
                            status_text: "exit status: 1".to_owned(),
                        })
                    }
                    None => Ok(ProgramOutcome::Success),
                }
            }
        }

        pub struct ProcessReplacementFixture {
            pub replacements: Mutex<Vec<String>>,
        }

        impl ProcessReplacement for ProcessReplacementFixture {
            type Error = FixtureError;

            fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error> {
                let line = std::iter::once(command.program())
                    .chain(command.arguments().iter().map(String::as_str))
                    .collect::<Vec<&str>>()
                    .join(" ");
                let mut replacements = self.replacements.lock().map_err(|error| FixtureError {
                    description: error.to_string(),
                })?;
                replacements.push(line);
                Err(FixtureError {
                    description: "the fixture replaces no process".to_owned(),
                })
            }
        }

        pub struct KernelParameterReaderFixture {
            pub command_line: String,
        }

        impl KernelParameterReader for KernelParameterReaderFixture {
            type Error = FixtureError;

            fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error> {
                let command_line = self.command_line.as_str();
                Ok(KernelParameters::from(command_line))
            }
        }

        pub struct PauseFixture {
            pub pauses: Mutex<Vec<Duration>>,
        }

        impl Pause for PauseFixture {
            fn pause(&self, duration: Duration) {
                if let Ok(mut pauses) = self.pauses.lock() {
                    pauses.push(duration);
                }
            }
        }

        pub struct PlanSourceFixture {
            pub plan: Plan,
        }

        impl PlanSource for PlanSourceFixture {
            type Error = FixtureError;

            fn try_read_plan(&self) -> Result<Plan, Self::Error> {
                let plan = self.plan.clone();
                Ok(plan)
            }
        }

        pub struct CompositionFixture;

        impl Composition for CompositionFixture {
            type ProgramRunner = ProgramRunnerFixture;
            type ProcessReplacement = ProcessReplacementFixture;
            type KernelParameterReader = KernelParameterReaderFixture;
            type Pause = PauseFixture;
            type PlanSource = PlanSourceFixture;
        }

        pub fn invocation_factory(program: &str, arguments: Vec<Argument>) -> Invocation {
            let parts = InvocationParts {
                program: program.to_owned(),
                arguments,
                environment: Vec::new(),
            };
            Invocation::from(parts)
        }

        pub fn step_factory(
            name: &str,
            program: &str,
            predecessors: &[&str],
            retry: Option<Retry>,
        ) -> Step {
            let invocation = invocation_factory(program, Vec::new());
            let predecessor_names = predecessors.iter().map(|text| Name::from(*text)).collect();
            let step_name = Name::from(name);
            let parts = StepParts {
                name: step_name,
                invocation,
                predecessors: predecessor_names,
                retry,
            };
            Step::from(parts)
        }

        pub fn conductor_factory(
            plan: Plan,
            failures: Vec<String>,
        ) -> Conductor<CompositionFixture> {
            let parts = ConductorParts {
                program_runner: ProgramRunnerFixture {
                    failures: Mutex::new(failures),
                    commands: Mutex::new(Vec::new()),
                },
                process_replacement: ProcessReplacementFixture {
                    replacements: Mutex::new(Vec::new()),
                },
                kernel_parameter_reader: KernelParameterReaderFixture {
                    command_line: "console=ttyS0 init=/nix/store/generation/activation".to_owned(),
                },
                pause: PauseFixture {
                    pauses: Mutex::new(Vec::new()),
                },
                plan_source: PlanSourceFixture { plan },
            };
            Conductor::from(parts)
        }

        pub fn plan_factory(
            steps: Vec<Step>,
            handoff: Option<Invocation>,
            rescue: Option<Invocation>,
        ) -> Plan {
            let parts = PlanParts {
                steps,
                handoff,
                rescue,
            };
            Plan::from(parts)
        }
    }

    mod helper {
        use super::*;

        pub fn recorded_lines(lines: &Mutex<Vec<String>>) -> Vec<String> {
            lines.lock().map(|guard| guard.clone()).unwrap_or_default()
        }
    }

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

        let commands = helper::recorded_lines(&conductor.program_runner.commands);
        let replacements = helper::recorded_lines(&conductor.process_replacement.replacements);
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
    fn a_step_that_fails_without_a_rescue_is_a_step_failure() {
        let mount = fixture::step_factory("mount", "/bin/mount", &[], None);
        let plan = fixture::plan_factory(vec![mount], None, None);
        let conductor = fixture::conductor_factory(plan, vec!["/bin/mount".to_owned()]);

        let outcome = conductor.try_conduct_plan();

        let expectation = Err(Error::StepFailure {
            step_name: "mount".to_owned(),
            status_text: "exit status: 1".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_step_that_fails_hands_the_process_to_the_rescue() {
        let mount = fixture::step_factory("mount", "/bin/mount", &[], None);
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(vec![mount], None, Some(rescue));
        let conductor = fixture::conductor_factory(plan, vec!["/bin/mount".to_owned()]);

        let outcome = conductor.try_conduct_plan();

        let replacements = helper::recorded_lines(&conductor.process_replacement.replacements);
        assert_eq!(replacements, vec!["/bin/sh"]);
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
        let failures = vec!["/bin/mount".to_owned(), "/bin/mount".to_owned()];
        let conductor = fixture::conductor_factory(plan, failures);

        let outcome = conductor.try_conduct_plan();

        let pauses = conductor
            .pause
            .pauses
            .lock()
            .map(|guard| guard.len())
            .unwrap_or_default();
        assert_eq!(pauses, 2);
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
            subject_name: "mount".to_owned(),
            parameter_name: "root".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }
}
