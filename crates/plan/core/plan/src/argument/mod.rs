#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Argument {
    Text { text: String },
    KernelParameter { parameter_name: String },
}
