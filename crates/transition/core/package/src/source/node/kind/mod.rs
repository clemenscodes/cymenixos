#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum SourceKind {
    Directory,
    PlainFile,
    ExecutableFile,
    Link { target: String },
}
