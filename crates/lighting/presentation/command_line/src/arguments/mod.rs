use std::path::PathBuf;

use clap::Args;

use crate::command::Command;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct Arguments {
    #[arg(long)]
    configuration: PathBuf,
    #[command(subcommand)]
    command: Command,
}

impl Arguments {
    #[must_use]
    pub fn configuration(&self) -> &PathBuf {
        &self.configuration
    }

    #[must_use]
    pub fn command(&self) -> &Command {
        &self.command
    }
}
