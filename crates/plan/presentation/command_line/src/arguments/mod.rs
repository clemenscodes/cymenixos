use std::path::PathBuf;

use clap::Parser;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos-plan",
    about = "Follows a plan of steps, then hands the process off"
)]
pub struct Arguments {
    plan_path: PathBuf,
}

impl Arguments {
    pub fn plan_path(&self) -> &PathBuf {
        &self.plan_path
    }
}
