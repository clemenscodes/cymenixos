use clap::Args;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct ExplanationArguments {
    pub key: Option<String>,
    pub adapter: Option<String>,
    #[arg(long)]
    pub generation: Option<String>,
}
