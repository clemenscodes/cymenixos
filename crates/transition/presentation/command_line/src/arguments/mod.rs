pub mod command;
pub mod request;

use clap::Parser;

use command::Command;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos",
    about = "Activates, boots and switches the generations of a machine, installs its storage and follows its plans"
)]
pub struct Arguments {
    #[command(subcommand)]
    command: Command,
}

impl Arguments {
    pub fn command(&self) -> &Command {
        &self.command
    }
}
