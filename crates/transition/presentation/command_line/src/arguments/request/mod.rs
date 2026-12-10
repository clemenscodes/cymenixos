pub mod card_request;
pub mod deployment_arguments;
pub mod explanation_arguments;
pub mod generation_source;
pub mod home_request;
pub mod installation_arguments;

use clap::Subcommand;

use card_request::CardRequest;
use deployment_arguments::DeploymentArguments;
use explanation_arguments::ExplanationArguments;
use generation_source::GenerationSource;
use home_request::HomeRequest;
use installation_arguments::InstallationArguments;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate {
        entry: String,
    },
    Boot {
        #[command(flatten)]
        source: GenerationSource,
        #[arg(long, requires = "generation")]
        root: Option<String>,
    },
    Switch {
        #[command(flatten)]
        source: GenerationSource,
    },
    RollBack,
    Next {
        flavor: String,
        generation: Option<usize>,
    },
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
    Install(InstallationArguments),
    Deploy(Box<DeploymentArguments>),
    Explain(ExplanationArguments),
    Unlock {
        host: String,
        #[arg(long, default_value_t = 22)]
        port: u16,
    },
    Enroll {
        #[arg(long)]
        salt: String,
        #[arg(long, default_value = "cymenixos")]
        relying_party: String,
        #[arg(long)]
        output: String,
        #[arg(long)]
        encrypted_passphrase: Option<String>,
    },
    Admit {
        host: String,
        #[arg(long)]
        flake: String,
        #[arg(long, default_value_t = 22)]
        port: u16,
        #[arg(long, default_value = "root")]
        account: String,
    },
    Accept,
    Card {
        #[command(subcommand)]
        request: CardRequest,
    },
    Seal {
        encrypted_file: String,
        #[arg(long = "recipient", required = true)]
        recipients: Vec<String>,
    },
    Wake {
        hardware_address: String,
        #[arg(long)]
        broadcast: Option<String>,
    },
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
