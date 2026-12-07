use clap::Args;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct Arguments {
    program_name: String,
}

impl Arguments {
    #[must_use]
    pub fn program_name(&self) -> &str {
        &self.program_name
    }
}
