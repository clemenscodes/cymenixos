use std::path::PathBuf;

use clap::Args;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct Arguments {
    plan_path: PathBuf,
}

impl Arguments {
    #[must_use]
    pub fn plan_path(&self) -> &PathBuf {
        &self.plan_path
    }
}
