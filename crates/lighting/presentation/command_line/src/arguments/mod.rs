use std::path::PathBuf;

use clap::Parser;

use crate::command::Command;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos-lighting",
    about = "Switches the lighting of every server of a configuration on and off and dims it"
)]
pub struct Arguments {
    #[arg(long)]
    configuration: PathBuf,
    #[command(subcommand)]
    command: Command,
}

impl Arguments {
    pub fn configuration(&self) -> &PathBuf {
        &self.configuration
    }

    pub fn command(&self) -> &Command {
        &self.command
    }
}
