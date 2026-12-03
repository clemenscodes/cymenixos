use plan_core_plan::argument::Argument;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(tag = "variant", rename_all = "snake_case", deny_unknown_fields)]
pub enum ArgumentDocument {
    Text { text: String },
    KernelParameter { parameter_name: String },
}

impl From<ArgumentDocument> for Argument {
    fn from(document: ArgumentDocument) -> Self {
        match document {
            ArgumentDocument::Text { text } => Self::Text { text },
            ArgumentDocument::KernelParameter { parameter_name } => {
                Self::KernelParameter { parameter_name }
            }
        }
    }
}
