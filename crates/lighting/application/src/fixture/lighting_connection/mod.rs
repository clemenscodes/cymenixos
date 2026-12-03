use std::cell::RefCell;
use std::rc::Rc;

use lighting_core_lighting::color::Color;
use lighting_core_lighting::controller::Controller;
use lighting_core_lighting::mode_settings::ModeSettings;
use lighting_core_lighting::zone::Zone;
use lighting_core_lighting::zone::parts::ZoneParts;

use crate::fixture::error::Error;
use crate::fixture::server_record::ServerRecord;
use crate::port::lighting_connection;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct LightingConnection {
    record: Rc<RefCell<ServerRecord>>,
}

impl From<Rc<RefCell<ServerRecord>>> for LightingConnection {
    fn from(record: Rc<RefCell<ServerRecord>>) -> Self {
        Self { record }
    }
}

impl lighting_connection::LightingConnection for LightingConnection {
    type Error = Error;

    fn try_read_controllers(&mut self) -> Result<Vec<Controller>, Self::Error> {
        let record = self.record.borrow();
        Ok(record
            .controllers()
            .iter()
            .cloned()
            .map(Controller::from)
            .collect())
    }

    fn try_resize_zone(
        &mut self,
        controller_index: usize,
        zone_index: usize,
        size: u32,
    ) -> Result<(), Self::Error> {
        let mut record = self.record.borrow_mut();
        let request = format!("resize {controller_index} {zone_index} {size}");
        record.record_request(request);
        if let Some(controller) = record.maybe_controller_mut(controller_index)
            && let Some(zone) = controller.zones.get_mut(zone_index)
        {
            let name = zone.name().to_owned();
            *zone = Zone::from(ZoneParts { name, size });
        }
        Ok(())
    }

    fn try_update_mode(
        &mut self,
        controller_index: usize,
        mode_index: usize,
        settings: &ModeSettings,
    ) -> Result<(), Self::Error> {
        let mut record = self.record.borrow_mut();
        let brightness = settings.maybe_brightness();
        let request = format!("mode {controller_index} {mode_index} {brightness:?}");
        record.record_request(request);
        if let Some(controller) = record.maybe_controller_mut(controller_index) {
            controller.active_mode_index = mode_index;
        }
        Ok(())
    }

    fn try_update_colors(
        &mut self,
        controller_index: usize,
        colors: &[Color],
    ) -> Result<(), Self::Error> {
        let mut record = self.record.borrow_mut();
        let count = colors.len();
        let request = format!("colors {controller_index} {count}");
        record.record_request(request);
        if let Some(controller) = record.maybe_controller_mut(controller_index) {
            controller.led_colors = colors.to_vec();
        }
        Ok(())
    }
}
