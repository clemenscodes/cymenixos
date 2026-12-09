use clap::Args;
use transition_application::storage::secret_placement::SecretPlacement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct DeploymentArguments {
    pub host: String,
    pub generation: String,
    #[arg(long)]
    pub image: String,
    #[arg(long = "image-secret", value_name = "SOURCE:TARGET")]
    pub image_secrets: Vec<SecretPlacement>,
    #[arg(long)]
    pub closure: String,
    #[arg(long, default_value_t = 22)]
    pub port: u16,
    #[arg(long, default_value = "root")]
    pub account: String,
    #[arg(long = "overwrite", value_name = "SERIAL")]
    pub overwrites: Vec<String>,
    #[arg(long)]
    pub key_file: Option<String>,
    #[arg(long)]
    pub passphrase_file: Option<String>,
    #[arg(long = "secret", value_name = "SOURCE:TARGET")]
    pub secrets: Vec<SecretPlacement>,
}
