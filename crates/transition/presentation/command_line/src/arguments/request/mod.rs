pub mod admission_arguments;
pub mod card_request;
pub mod deployment_arguments;
pub mod enrollment_arguments;
pub mod explanation_arguments;
pub mod generation_source;
pub mod installation_arguments;

use clap::Subcommand;

use admission_arguments::AdmissionArguments;
use card_request::CardRequest;
use deployment_arguments::DeploymentArguments;
use enrollment_arguments::EnrollmentArguments;
use explanation_arguments::ExplanationArguments;
use generation_source::GenerationSource;
use installation_arguments::InstallationArguments;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate {
        entry: String,
    },
    Hierarchy {
        generation: String,
        #[arg(long)]
        contents: bool,
        #[arg(long, conflicts_with = "contents")]
        location: bool,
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
        #[arg(long, requires = "generation")]
        host: Option<String>,
        #[arg(long, default_value_t = 22, requires = "host")]
        port: u16,
        #[arg(long, requires = "host")]
        account: Option<String>,
    },
    RollBack,
    Start,
    Next {
        flavor: String,
        generation: Option<usize>,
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
    Enroll(EnrollmentArguments),
    Admit {
        #[command(flatten)]
        machine: AdmissionArguments,
        #[arg(long)]
        firmware_image: Option<String>,
    },
    Accept,
    Revoke {
        #[command(flatten)]
        machine: AdmissionArguments,
        #[arg(long)]
        firmware_image: String,
    },
    Discard,
    Card {
        #[command(subcommand)]
        request: CardRequest,
    },
    Extract {
        document: String,
        name: String,
        #[arg(long)]
        key_file: String,
    },
    Split {
        directory: String,
        #[arg(long = "recipient", required = true)]
        recipients: Vec<String>,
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
        report: bool,
        #[arg(long)]
        confirmation: bool,
        #[arg(long)]
        key_file: Option<String>,
        #[arg(long)]
        passphrase_file: Option<String>,
    },
}
