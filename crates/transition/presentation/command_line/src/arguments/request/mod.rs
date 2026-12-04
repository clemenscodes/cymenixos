pub mod deployment_arguments;
pub mod home_request;

use clap::Subcommand;

use deployment_arguments::DeploymentArguments;
use home_request::HomeRequest;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate {
        entry: String,
    },
    Boot {
        generation: String,
        #[arg(long)]
        root: Option<String>,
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
    Install {
        generation: String,
        #[arg(long)]
        plan: bool,
        #[arg(long = "overwrite", value_name = "SERIAL")]
        overwrites: Vec<String>,
        #[arg(long)]
        key_file: Option<String>,
        #[arg(long)]
        passphrase_file: Option<String>,
        #[arg(long)]
        closure: Option<String>,
    },
    Deploy(DeploymentArguments),
    Table {
        description: String,
        disk: String,
    },
    Migrate {
        generation: String,
        #[arg(long)]
        plan: bool,
        #[arg(long)]
        confirmation: bool,
        #[arg(long)]
        key_file: Option<String>,
        #[arg(long)]
        passphrase_file: Option<String>,
    },
}
