use lighting_core_lighting::mode_refresh;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum ModeRefresh {
    #[default]
    Immediate,
    Detour,
}

impl From<ModeRefresh> for mode_refresh::ModeRefresh {
    fn from(mode_refresh: ModeRefresh) -> Self {
        match mode_refresh {
            ModeRefresh::Immediate => Self::Immediate,
            ModeRefresh::Detour => Self::Detour,
        }
    }
}
