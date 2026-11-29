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
            Self::StepDuplicate { step_name } => {
                write!(formatter, "the plan names the step {step_name} twice")
            }
            Self::PredecessorAbsence {
                step_name,
                predecessor_name,
            } => write!(
                formatter,
                "the step {step_name} follows the step {predecessor_name}, which the plan does not name"
            ),
            Self::Cycle { step_names } => {
                let joined_names = step_names.join(", ");
                write!(
                    formatter,
                    "the steps {joined_names} follow each other in a cycle"
                )
            }
        }
    }
}

impl core::error::Error for Error {}
