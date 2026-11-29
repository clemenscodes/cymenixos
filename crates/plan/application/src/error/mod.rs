use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    PlanSource {
        description: String,
    },
    PlanOrder {
        description: String,
    },
    KernelParameterRead {
        description: String,
    },
    KernelParameterAbsence {
        subject_name: String,
        parameter_name: String,
    },
    StepFailure {
        step_name: String,
        status_text: String,
    },
    Replacement {
        program: String,
        description: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::PlanSource { description } => {
                write!(formatter, "the plan cannot be read: {description}")
            }
            Self::PlanOrder { description } => {
                write!(
                    formatter,
                    "the steps of the plan have no order: {description}"
                )
            }
            Self::KernelParameterRead { description } => write!(
                formatter,
                "the parameters of the kernel cannot be read: {description}"
            ),
            Self::KernelParameterAbsence {
                subject_name,
                parameter_name,
            } => write!(
                formatter,
                "{subject_name} needs the parameter {parameter_name} of the kernel, and the command line of the kernel states none"
            ),
            Self::StepFailure {
                step_name,
                status_text,
            } => write!(formatter, "the step {step_name} ended with {status_text}"),
            Self::Replacement {
                program,
                description,
            } => write!(
                formatter,
                "the process cannot be replaced by {program}: {description}"
            ),
        }
    }
}

impl core::error::Error for Error {}
