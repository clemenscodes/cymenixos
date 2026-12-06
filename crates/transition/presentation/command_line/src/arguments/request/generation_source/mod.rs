use clap::Args;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct GenerationSource {
    pub generation: Option<String>,
    #[arg(long, conflicts_with = "generation")]
    pub flake: Option<String>,
    #[arg(last = true, conflicts_with = "generation")]
    pub build_arguments: Vec<String>,
}
