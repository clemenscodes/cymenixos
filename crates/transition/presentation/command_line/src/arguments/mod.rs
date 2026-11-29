use clap::Parser;
use clap::Subcommand;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos",
    about = "Activates, boots and switches the generations of a machine"
)]
pub struct Arguments {
    #[command(subcommand)]
    request: Request,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate { entry: String },
    Boot { generation: String },
    Switch { generation: String },
    RollBack,
}

impl Arguments {
    pub fn request(&self) -> &Request {
        &self.request
    }
}
