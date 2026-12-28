pub mod parts;

use alloc::borrow::ToOwned;
use alloc::vec;
use alloc::vec::Vec;
use core::time::Duration;

use crate::Error;
use crate::action::Action;
use crate::check::Check;
use crate::color::Color;
use crate::controller::Controller;
use crate::controller_configuration::ControllerConfiguration;
use crate::controller_configuration::parts::ControllerConfigurationParts;
use crate::device::Device;
use crate::identity_match::IdentityMatch;
use crate::look::Look;
use crate::mode_refresh::ModeRefresh;
use crate::mode_settings::ModeSettings;
use crate::percentage::Percentage;
use crate::server_address::ServerAddress;
use parts::ConfigurationParts;

const DARKNESS_MODE_NAMES: [&str; 3] = ["Off", "Direct", "Static"];
const DETOUR_PAUSE: Duration = Duration::from_millis(500);

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Configuration {
    servers: Vec<ServerAddress>,
    devices: Vec<Device>,
}

impl From<ConfigurationParts> for Configuration {
    fn from(parts: ConfigurationParts) -> Self {
        let ConfigurationParts { servers, devices } = parts;
        Self { servers, devices }
    }
}

impl Configuration {
    #[must_use]
    pub fn servers(&self) -> &[ServerAddress] {
        &self.servers
    }

    #[must_use]
    pub fn devices(&self) -> &[Device] {
        &self.devices
    }

    #[must_use]
    pub fn maybe_device(&self, controller: &Controller) -> Option<&Device> {
        let identity_device = |identity_match: IdentityMatch| {
            self.devices
                .iter()
                .find(|device| device.identity().maybe_match(controller) == Some(identity_match))
        };
        identity_device(IdentityMatch::Serial).or_else(|| identity_device(IdentityMatch::Name))
    }

    pub fn try_illumination_configuration(
        &self,
        controller: &Controller,
        brightness: Percentage,
    ) -> Result<ControllerConfiguration, Error> {
        let Some(device) = self.maybe_device(controller) else {
            return Ok(ControllerConfiguration::default());
        };
        let resize_actions = Self::zone_actions(device, controller);
        Self::try_look_configuration(
            controller,
            device.illumination(),
            brightness,
            resize_actions,
        )
    }

    pub fn try_dimming_configuration(
        &self,
        controller: &Controller,
        brightness: Percentage,
    ) -> Result<ControllerConfiguration, Error> {
        let Some(device) = self.maybe_device(controller) else {
            return Ok(ControllerConfiguration::default());
        };
        let resize_actions = Self::zone_actions(device, controller);
        let look = device.illumination();
        let brightness_presence = controller
            .maybe_mode(look.effect())
            .and_then(|mode| mode.maybe_brightness_range())
            .is_some();
        if brightness_presence {
            Self::try_look_configuration(controller, look, brightness, resize_actions)
        } else {
            let parts = ControllerConfigurationParts {
                actions: resize_actions,
                ..ControllerConfigurationParts::default()
            };
            Ok(ControllerConfiguration::from(parts))
        }
    }

    pub fn try_darkness_configuration(
        &self,
        controller: &Controller,
    ) -> Result<ControllerConfiguration, Error> {
        let darkness_look = self
            .maybe_device(controller)
            .and_then(|device| device.maybe_darkness());
        if let Some(look) = darkness_look {
            return Self::try_look_configuration(controller, look, Percentage::FULL, Vec::new());
        }
        let maybe_mode_index = DARKNESS_MODE_NAMES
            .iter()
            .find_map(|name| controller.maybe_mode_index(name));
        let Some(mode_index) = maybe_mode_index else {
            return Ok(ControllerConfiguration::default());
        };
        let Some(mode) = controller.modes().get(mode_index) else {
            return Ok(ControllerConfiguration::default());
        };
        let mode_name = mode.name().to_owned();
        let settings = mode.darkness_settings();
        let mut actions = vec![Action::ModeUpdate {
            mode_index,
            settings,
        }];
        let led_count = controller.led_colors().len();
        if mode_name.eq_ignore_ascii_case("direct") && led_count > 0 {
            let colors = vec![Color::BLACK; led_count];
            actions.push(Action::ColorUpdate { colors });
        }
        let parts = ControllerConfigurationParts {
            actions,
            check: Some(Check::Darkness { mode_name }),
            absent_mode_name: None,
        };
        Ok(ControllerConfiguration::from(parts))
    }

    fn zone_actions(device: &Device, controller: &Controller) -> Vec<Action> {
        device
            .zone_sizes()
            .iter()
            .filter_map(|zone_size| {
                let zone_index = controller
                    .zones()
                    .iter()
                    .position(|zone| zone.name() == zone_size.name())?;
                let zone = controller.zones().get(zone_index)?;
                let size = zone_size.size();
                if zone.size() == size {
                    None
                } else {
                    Some(Action::ZoneResize { zone_index, size })
                }
            })
            .collect()
    }

    fn try_look_configuration(
        controller: &Controller,
        look: &Look,
        brightness: Percentage,
        mut actions: Vec<Action>,
    ) -> Result<ControllerConfiguration, Error> {
        let effect = look.effect();
        let Some(mode_index) = controller.maybe_mode_index(effect) else {
            let parts = ControllerConfigurationParts {
                actions,
                check: None,
                absent_mode_name: Some(effect.to_owned()),
            };
            return Ok(ControllerConfiguration::from(parts));
        };
        let Some(mode) = controller.modes().get(mode_index) else {
            return Ok(ControllerConfiguration::default());
        };
        let detour_presence = controller.mode_refresh() == ModeRefresh::Detour
            && controller
                .maybe_active_mode()
                .is_some_and(|active_mode| active_mode.name().eq_ignore_ascii_case(effect));
        if detour_presence
            && let Some(detour_mode_index) = controller.maybe_detour_mode_index(effect)
        {
            actions.push(Action::ModeUpdate {
                mode_index: detour_mode_index,
                settings: ModeSettings::default(),
            });
            actions.push(Action::Pause {
                duration: DETOUR_PAUSE,
            });
        }
        let settings = mode.try_illumination_settings(look, brightness)?;
        actions.push(Action::ModeUpdate {
            mode_index,
            settings,
        });
        let led_count = controller.led_colors().len();
        let direct_mode = mode.name().eq_ignore_ascii_case("direct");
        if direct_mode
            && led_count > 0
            && let Some(color) = look.colors().first()
        {
            let colors = vec![*color; led_count];
            actions.push(Action::ColorUpdate { colors });
        }
        let mode_name = mode.name().to_owned();
        let parts = ControllerConfigurationParts {
            actions,
            check: Some(Check::ActiveMode { mode_name }),
            absent_mode_name: None,
        };
        Ok(ControllerConfiguration::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::controller::parts::ControllerParts;
    use crate::controller_identity::ControllerIdentity;
    use crate::controller_identity::parts::ControllerIdentityParts;
    use crate::device::parts::DeviceParts;
    use crate::look::parts::LookParts;
    use crate::mode::Mode;
    use crate::mode::parts::ModeParts;
    use crate::mode_settings::parts::ModeSettingsParts;
    use crate::range::Range;
    use crate::range::parts::RangeParts;
    use crate::zone::Zone;
    use crate::zone::parts::ZoneParts;
    use crate::zone_size::ZoneSize;
    use crate::zone_size::parts::ZoneSizeParts;

    fn named_mode(name: &str) -> Mode {
        Mode::from(ModeParts {
            name: name.to_owned(),
            ..ModeParts::default()
        })
    }

    fn bright_mode(name: &str) -> Mode {
        let brightness_range = Range::from(RangeParts {
            minimum: 0,
            maximum: 100,
        });
        Mode::from(ModeParts {
            name: name.to_owned(),
            brightness_range: Some(brightness_range),
            ..ModeParts::default()
        })
    }

    fn memory_controller(serial: &str, mode_refresh: ModeRefresh) -> Controller {
        let zone = Zone::from(ZoneParts {
            name: "Header".to_owned(),
            size: 8,
        });
        Controller::from(ControllerParts {
            name: "DRAM".to_owned(),
            serial: serial.to_owned(),
            modes: vec![
                named_mode("Off"),
                named_mode("Direct"),
                bright_mode("Rainbow Wave"),
            ],
            active_mode_index: 2,
            zones: vec![zone],
            led_colors: vec![Color::BLACK; 2],
            mode_refresh,
        })
    }

    fn effect_look(effect: &str) -> Look {
        Look::from(LookParts {
            effect: effect.to_owned(),
            colors: Vec::new(),
            speed: None,
            brightness: None,
            direction: None,
        })
    }

    fn device(serial: Option<&str>, effect: &str) -> Device {
        let identity = ControllerIdentity::from(ControllerIdentityParts {
            name: "DRAM".to_owned(),
            serial: serial.map(str::to_owned),
        });
        let zone_size = ZoneSize::from(ZoneSizeParts {
            name: "Header".to_owned(),
            size: 60,
        });
        Device::from(DeviceParts {
            identity,
            illumination: effect_look(effect),
            darkness: None,
            zone_sizes: vec![zone_size],
        })
    }

    fn configuration(devices: Vec<Device>) -> Configuration {
        Configuration::from(ConfigurationParts {
            servers: Vec::new(),
            devices,
        })
    }

    #[test]
    fn the_illumination_resizes_the_zones_and_sets_the_mode_of_the_look() -> Result<(), Error> {
        let configuration = configuration(vec![device(None, "Rainbow Wave")]);
        let controller = memory_controller("", ModeRefresh::Immediate);

        let controller_configuration =
            configuration.try_illumination_configuration(&controller, Percentage::FULL)?;

        let settings = ModeSettings::from(ModeSettingsParts {
            brightness: Some(100),
            ..ModeSettingsParts::default()
        });
        let expectation = ControllerConfiguration::from(ControllerConfigurationParts {
            actions: vec![
                Action::ZoneResize {
                    zone_index: 0,
                    size: 60,
                },
                Action::ModeUpdate {
                    mode_index: 2,
                    settings,
                },
            ],
            check: Some(Check::ActiveMode {
                mode_name: "Rainbow Wave".to_owned(),
            }),
            absent_mode_name: None,
        });
        assert_eq!(controller_configuration, expectation);
        Ok(())
    }

    #[test]
    fn a_device_named_by_its_serial_wins_over_one_named_by_its_name() {
        let configuration = configuration(vec![
            device(None, "Rainbow Wave"),
            device(Some("1234"), "Direct"),
        ]);
        let controller = memory_controller("1234", ModeRefresh::Immediate);

        let maybe_device = configuration.maybe_device(&controller);

        let effect = maybe_device.map(|chosen| chosen.illumination().effect());
        assert_eq!(effect, Some("Direct"));
    }

    #[test]
    fn a_look_whose_mode_the_controller_lacks_names_that_mode() -> Result<(), Error> {
        let configuration = configuration(vec![device(None, "Spectrum")]);
        let controller = memory_controller("", ModeRefresh::Immediate);

        let controller_configuration =
            configuration.try_illumination_configuration(&controller, Percentage::FULL)?;

        assert_eq!(
            controller_configuration.maybe_absent_mode_name(),
            Some("Spectrum")
        );
        assert_eq!(controller_configuration.maybe_check(), None);
        Ok(())
    }

    #[test]
    fn a_controller_with_a_detour_passes_another_mode_first() -> Result<(), Error> {
        let configuration = configuration(vec![device(None, "Rainbow Wave")]);
        let controller = memory_controller("wireless:1", ModeRefresh::Detour);

        let controller_configuration =
            configuration.try_illumination_configuration(&controller, Percentage::FULL)?;

        let detour = controller_configuration
            .actions()
            .get(1..3)
            .map(<[Action]>::to_vec);
        let expectation = vec![
            Action::ModeUpdate {
                mode_index: 0,
                settings: ModeSettings::default(),
            },
            Action::Pause {
                duration: DETOUR_PAUSE,
            },
        ];
        assert_eq!(detour, Some(expectation));
        Ok(())
    }

    #[test]
    fn darkness_without_a_look_switches_to_the_off_mode_of_the_controller() -> Result<(), Error> {
        let configuration = configuration(Vec::new());
        let controller = memory_controller("", ModeRefresh::Immediate);

        let controller_configuration = configuration.try_darkness_configuration(&controller)?;

        let expectation = ControllerConfiguration::from(ControllerConfigurationParts {
            actions: vec![Action::ModeUpdate {
                mode_index: 0,
                settings: ModeSettings::default(),
            }],
            check: Some(Check::Darkness {
                mode_name: "Off".to_owned(),
            }),
            absent_mode_name: None,
        });
        assert_eq!(controller_configuration, expectation);
        Ok(())
    }

    #[test]
    fn dimming_a_look_without_brightness_only_resizes_the_zones() -> Result<(), Error> {
        let configuration = configuration(vec![device(None, "Direct")]);
        let controller = memory_controller("", ModeRefresh::Immediate);

        let controller_configuration =
            configuration.try_dimming_configuration(&controller, Percentage::FULL)?;

        let expectation = ControllerConfiguration::from(ControllerConfigurationParts {
            actions: vec![Action::ZoneResize {
                zone_index: 0,
                size: 60,
            }],
            check: None,
            absent_mode_name: None,
        });
        assert_eq!(controller_configuration, expectation);
        Ok(())
    }
}
