#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum ModeRefresh {
    #[default]
    Immediate,
    Detour,
}
