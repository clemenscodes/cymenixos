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
    Step {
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
            Self::PlanSource { description } => write!(formatter, "plan: {description}"),
            Self::PlanOrder { description } => write!(formatter, "plan order: {description}"),
            Self::KernelParameterRead { description } => {
                write!(formatter, "kernel parameters: {description}")
            }
            Self::KernelParameterAbsence {
                subject_name,
                parameter_name,
            } => write!(
                formatter,
                "{subject_name}: no kernel parameter {parameter_name}"
            ),
            Self::Step {
                step_name,
                status_text,
            } => write!(formatter, "step {step_name} failed ({status_text})"),
            Self::Replacement {
                program,
                description,
            } => write!(formatter, "exec {program} failed: {description}"),
        }
    }
}

impl core::error::Error for Error {}
