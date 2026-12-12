use clap::Args;
use transition_application::storage::secret_placement::SecretPlacement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct DeploymentArguments {
    pub host: String,
    #[arg(required_unless_present = "flake", requires_all = ["image", "closure"])]
    pub generation: Option<String>,
    #[arg(long, conflicts_with = "generation")]
    pub flake: Option<String>,
    #[arg(long, requires = "generation")]
    pub image: Option<String>,
    #[arg(long = "image-secret", value_name = "SOURCE:TARGET")]
    pub image_secrets: Vec<SecretPlacement>,
    #[arg(long, requires = "generation")]
    pub closure: Option<String>,
    #[arg(long, default_value_t = 22)]
    pub port: u16,
    #[arg(long, default_value = "root")]
    pub account: String,
    #[arg(long)]
    pub key_file: Option<String>,
    #[arg(long)]
    pub passphrase_file: Option<String>,
    #[arg(long = "secret", value_name = "SOURCE:TARGET")]
    pub secrets: Vec<SecretPlacement>,
    #[arg(long)]
    pub partial_cards: bool,
    #[arg(long)]
    pub cold_start: bool,
}
