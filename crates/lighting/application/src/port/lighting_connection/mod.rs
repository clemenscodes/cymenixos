use crate::color::Color;
use crate::controller::Controller;
use crate::mode_settings::ModeSettings;

pub trait LightingConnection {
    type Error: core::error::Error;

    fn try_read_controllers(&mut self) -> Result<Vec<Controller>, Self::Error>;

    fn try_resize_zone(
        &mut self,
        controller_index: usize,
        zone_index: usize,
        size: u32,
    ) -> Result<(), Self::Error>;

    fn try_update_mode(
        &mut self,
        controller_index: usize,
        mode_index: usize,
        settings: &ModeSettings,
    ) -> Result<(), Self::Error>;

    fn try_update_colors(
        &mut self,
        controller_index: usize,
        colors: &[Color],
    ) -> Result<(), Self::Error>;
}
