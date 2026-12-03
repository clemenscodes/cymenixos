use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    StepDuplicate {
        step_name: String,
    },
    PredecessorAbsence {
        step_name: String,
        predecessor_name: String,
    },
    Cycle {
        step_names: Vec<String>,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::StepDuplicate { step_name } => write!(formatter, "step {step_name} named twice"),
            Self::PredecessorAbsence {
                step_name,
                predecessor_name,
            } => write!(
                formatter,
                "step {step_name}: unknown predecessor {predecessor_name}"
            ),
            Self::Cycle { step_names } => {
                let joined_names = step_names.join(", ");
                write!(formatter, "cycle among steps {joined_names}")
            }
        }
    }
}

impl core::error::Error for Error {}
