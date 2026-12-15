use clap::Args;
use transition_application::storage::secret_placement::SecretPlacement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct InstallationArguments {
    pub generation: String,
    #[arg(long)]
    pub report: bool,
    #[arg(long = "overwrite", value_name = "SERIAL")]
    pub overwrites: Vec<String>,
    #[arg(long)]
    pub key_file: Option<String>,
    #[arg(long)]
    pub passphrase_file: Option<String>,
    #[arg(long)]
    pub closure: Option<String>,
    #[arg(long, conflicts_with = "closure_network")]
    pub closure_socket: Option<String>,
    #[arg(long, value_name = "DERIVATION")]
    pub closure_network: Option<String>,
    #[arg(long, value_name = "DIRECTORY")]
    pub declaration: Option<String>,
    #[arg(long = "secret", value_name = "SOURCE:TARGET")]
    pub secrets: Vec<SecretPlacement>,
    #[arg(long = "copy", value_name = "SOURCE:TARGET")]
    pub copies: Vec<SecretPlacement>,
}
