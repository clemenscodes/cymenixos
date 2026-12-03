pub mod home_request;

use clap::Subcommand;

use home_request::HomeRequest;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate {
        entry: String,
    },
    Boot {
        generation: String,
    },
    Switch {
        generation: String,
    },
    RollBack,
    Place {
        home_generation: String,
        state_directory: String,
    },
    Home {
        #[command(subcommand)]
        request: HomeRequest,
    },
    Rights {
        #[arg(required_unless_present = "resource", conflicts_with = "resource")]
        account: Option<String>,
        #[arg(long)]
        resource: Option<String>,
    },
}
