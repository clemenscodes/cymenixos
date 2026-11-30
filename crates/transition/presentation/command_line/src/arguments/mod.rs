pub mod request;

use clap::Parser;

use request::Request;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos",
    about = "Activates, boots and switches the generations of a machine"
)]
pub struct Arguments {
    #[command(subcommand)]
    request: Request,
}

impl Arguments {
    pub fn request(&self) -> &Request {
        &self.request
    }
}
