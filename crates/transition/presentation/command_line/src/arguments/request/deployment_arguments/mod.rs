use clap::Args;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct DeploymentArguments {
    pub host: String,
    pub generation: String,
    #[arg(long)]
    pub image: String,
    #[arg(long)]
    pub closure: String,
    #[arg(long, default_value_t = 22)]
    pub port: u16,
    #[arg(long = "overwrite", value_name = "SERIAL")]
    pub overwrites: Vec<String>,
    #[arg(long)]
    pub key_file: Option<String>,
    #[arg(long)]
    pub passphrase_file: Option<String>,
}
