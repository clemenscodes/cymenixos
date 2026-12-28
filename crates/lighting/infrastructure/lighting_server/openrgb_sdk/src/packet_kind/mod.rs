#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum PacketKind {
    ControllerCount,
    ControllerData,
    ProtocolVersion,
    ClientName,
    ZoneResize,
    LedUpdate,
    ModeUpdate,
}

impl PacketKind {
    pub fn code(self) -> u32 {
        match self {
            Self::ControllerCount => 0,
            Self::ControllerData => 1,
            Self::ProtocolVersion => 40,
            Self::ClientName => 50,
            Self::ZoneResize => 1000,
            Self::LedUpdate => 1050,
            Self::ModeUpdate => 1101,
        }
    }
}
