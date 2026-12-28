pub mod parts;

use core::time::Duration;
use std::collections::BTreeMap;
use std::collections::BTreeSet;

use lighting_core_lighting::action::Action;
use lighting_core_lighting::appearance::Appearance;
use lighting_core_lighting::brightness_adjustment;
use lighting_core_lighting::check::Check;
use lighting_core_lighting::configuration::Configuration;
use lighting_core_lighting::conformity::Conformity;
use lighting_core_lighting::controller::Controller;
use lighting_core_lighting::controller_configuration::ControllerConfiguration;
use lighting_core_lighting::lighting_state;
use lighting_core_lighting::lighting_state::parts::LightingStateParts;

use crate::Error;
use crate::brightness_adjustment::BrightnessAdjustment;
use crate::color::Color;
use crate::composition::Composition;
use crate::finding::Finding;
use crate::lighting_state::LightingState;
use crate::mode_settings::ModeSettings;
use crate::outcome::Outcome;
use crate::outcome::parts::OutcomeParts;
use crate::port::configuration_source::ConfigurationSource;
use crate::port::lighting_connection::LightingConnection;
use crate::port::lighting_server::LightingServer;
use crate::port::pause::Pause;
use crate::port::state_store::StateStore;
use crate::round::Round;
use crate::server_address::ServerAddress;
use parts::LightingParts;

const ATTEMPT_COUNT: usize = 3;
const FIRST_SETTLEMENT: Duration = Duration::from_millis(300);
const FOLLOWING_SETTLEMENT: Duration = Duration::from_secs(1);
const RECONNECTION_PAUSE: Duration = Duration::from_secs(1);

pub struct Lighting<C: Composition> {
    configuration_source: C::ConfigurationSource,
    state_store: C::StateStore,
    server: C::LightingServer,
    pause: C::Pause,
}

impl<C: Composition> From<LightingParts<C>> for Lighting<C> {
    fn from(parts: LightingParts<C>) -> Self {
        let LightingParts {
            configuration_source,
            state_store,
            server,
            pause,
        } = parts;
        Self {
            configuration_source,
            state_store,
            server,
            pause,
        }
    }
}

impl<C: Composition> Lighting<C> {
    pub fn try_read_state(&self) -> Result<LightingState, Error> {
        self.state_store
            .try_read_state()
            .map_err(|error| Error::State {
                description: error.to_string(),
            })
    }

    pub fn try_switch_on(&self) -> Result<Outcome, Error> {
        let configuration = self.try_read_configuration()?;
        let state = self.try_read_domain_state()?;
        let brightness = state.brightness();
        let configuration_source = |controller: &Controller| {
            configuration.try_illumination_configuration(controller, brightness)
        };
        let findings = self.realize_controller_configurations(&configuration, configuration_source);
        let parts = LightingStateParts {
            appearance: Appearance::Illumination,
            brightness,
        };
        self.try_conclude(parts, findings)
    }

    pub fn try_switch_off(&self) -> Result<Outcome, Error> {
        let configuration = self.try_read_configuration()?;
        let state = self.try_read_domain_state()?;
        let configuration_source =
            |controller: &Controller| configuration.try_darkness_configuration(controller);
        let findings = self.realize_controller_configurations(&configuration, configuration_source);
        let parts = LightingStateParts {
            appearance: Appearance::Darkness,
            brightness: state.brightness(),
        };
        self.try_conclude(parts, findings)
    }

    pub fn try_toggle(&self) -> Result<Outcome, Error> {
        let state = self.try_read_domain_state()?;
        match state.appearance() {
            Appearance::Illumination => self.try_switch_off(),
            Appearance::Darkness => self.try_switch_on(),
        }
    }

    pub fn try_adjust_brightness(
        &self,
        adjustment: BrightnessAdjustment,
    ) -> Result<Outcome, Error> {
        let state = self.try_read_domain_state()?;
        let brightness = brightness_adjustment::BrightnessAdjustment::from(adjustment)
            .try_brightness(state.brightness())
            .map_err(|error| Error::Brightness {
                description: error.to_string(),
            })?;
        let appearance = state.appearance();
        let findings = match appearance {
            Appearance::Illumination => {
                let configuration = self.try_read_configuration()?;
                let configuration_source = |controller: &Controller| {
                    configuration.try_dimming_configuration(controller, brightness)
                };
                self.realize_controller_configurations(&configuration, configuration_source)
            }
            Appearance::Darkness => Vec::new(),
        };
        let parts = LightingStateParts {
            appearance,
            brightness,
        };
        self.try_conclude(parts, findings)
    }

    fn try_read_domain_state(&self) -> Result<lighting_state::LightingState, Error> {
        let state = self.try_read_state()?;
        Ok(state.into())
    }

    fn try_read_configuration(&self) -> Result<Configuration, Error> {
        self.configuration_source
            .try_read_configuration()
            .map(Configuration::from)
            .map_err(|error| Error::Configuration {
                description: error.to_string(),
            })
    }

    fn try_conclude(
        &self,
        state_parts: LightingStateParts,
        findings: Vec<Finding>,
    ) -> Result<Outcome, Error> {
        let state = LightingState::from(lighting_state::LightingState::from(state_parts));
        self.state_store
            .try_write_state(&state)
            .map_err(|error| Error::State {
                description: error.to_string(),
            })?;
        let parts = OutcomeParts { state, findings };
        Ok(Outcome::from(parts))
    }

    fn realize_controller_configurations<P>(
        &self,
        configuration: &Configuration,
        configuration_source: P,
    ) -> Vec<Finding>
    where
        P: Fn(&Controller) -> Result<ControllerConfiguration, lighting_core_lighting::Error>,
    {
        let mut findings = Vec::new();
        for domain_server in configuration.servers() {
            let server = ServerAddress::from(domain_server.clone());
            let server_findings =
                self.realize_server_configurations(&server, &configuration_source);
            findings.extend(server_findings);
        }
        findings
    }

    fn realize_server_configurations<P>(
        &self,
        server: &ServerAddress,
        configuration_source: &P,
    ) -> Vec<Finding>
    where
        P: Fn(&Controller) -> Result<ControllerConfiguration, lighting_core_lighting::Error>,
    {
        let server_text = server.to_string();
        let mut findings = Vec::new();
        let mut maybe_pending: Option<BTreeSet<usize>> = None;
        let mut controller_names = BTreeMap::new();
        for attempt in 0..ATTEMPT_COUNT {
            match self.server.try_connect(server) {
                Ok(mut connection) => {
                    let round = Round {
                        maybe_pending: maybe_pending.as_ref(),
                        controller_names: &mut controller_names,
                        findings: &mut findings,
                        attempt,
                    };
                    match self.try_realize_round(&mut connection, configuration_source, round) {
                        Ok(pending) => maybe_pending = Some(pending),
                        Err(error) => findings.push(Finding::ServerExchange {
                            server: server_text.clone(),
                            description: error.to_string(),
                        }),
                    }
                }
                Err(error) => findings.push(Finding::ServerConnection {
                    server: server_text.clone(),
                    description: error.to_string(),
                }),
            }
            if maybe_pending.as_ref().is_some_and(BTreeSet::is_empty) {
                return findings;
            }
            self.pause.pause(RECONNECTION_PAUSE);
        }
        let omitted_names = match &maybe_pending {
            Some(pending) => pending
                .iter()
                .filter_map(|index| controller_names.get(index).cloned())
                .collect(),
            None => Vec::new(),
        };
        findings.push(Finding::Omission {
            server: server_text,
            controller_names: omitted_names,
        });
        findings
    }

    fn try_realize_round<P>(
        &self,
        connection: &mut <C::LightingServer as LightingServer>::Connection,
        configuration_source: &P,
        round: Round<'_>,
    ) -> Result<BTreeSet<usize>, Error>
    where
        P: Fn(&Controller) -> Result<ControllerConfiguration, lighting_core_lighting::Error>,
    {
        let Round {
            maybe_pending,
            controller_names,
            findings,
            attempt,
        } = round;
        let controllers = Self::try_read_controllers(connection)?;
        let mut checks: BTreeMap<usize, Option<Check>> = BTreeMap::new();
        for (controller_index, controller) in controllers.iter().enumerate() {
            let pending_presence =
                maybe_pending.is_none_or(|pending| pending.contains(&controller_index));
            if !pending_presence {
                continue;
            }
            let controller_name = controller.name().to_owned();
            let controller_configuration = match configuration_source(controller) {
                Ok(controller_configuration) => controller_configuration,
                Err(error) => {
                    findings.push(Finding::ControllerConfiguration {
                        controller_name,
                        description: error.to_string(),
                    });
                    continue;
                }
            };
            if let Some(mode_name) = controller_configuration.maybe_absent_mode_name() {
                findings.push(Finding::ModeAbsence {
                    controller_name: controller_name.clone(),
                    mode_name: mode_name.to_owned(),
                });
            }
            let realization =
                self.try_realize_actions(connection, controller_index, &controller_configuration);
            let Some(check) = controller_configuration.maybe_check() else {
                continue;
            };
            controller_names.insert(controller_index, controller_name.clone());
            match realization {
                Ok(()) => {
                    checks.insert(controller_index, Some(check.clone()));
                }
                Err(error) => {
                    findings.push(Finding::ControllerUpdate {
                        controller_name,
                        description: error.to_string(),
                    });
                    checks.insert(controller_index, None);
                }
            }
        }
        let settlement = if attempt == 0 {
            FIRST_SETTLEMENT
        } else {
            FOLLOWING_SETTLEMENT
        };
        self.pause.pause(settlement);
        let refreshed_controllers = Self::try_read_controllers(connection)?;
        let mut pending = BTreeSet::new();
        for (controller_index, maybe_check) in &checks {
            let maybe_conformity = maybe_check.as_ref().and_then(|check| {
                let controller = refreshed_controllers.get(*controller_index)?;
                Some(check.conformity(controller))
            });
            if maybe_conformity != Some(Conformity::Conformance) {
                pending.insert(*controller_index);
            }
        }
        Ok(pending)
    }

    fn try_read_controllers(
        connection: &mut <C::LightingServer as LightingServer>::Connection,
    ) -> Result<Vec<Controller>, Error> {
        let controllers =
            connection
                .try_read_controllers()
                .map_err(|error| Error::Controllers {
                    description: error.to_string(),
                })?;
        Ok(controllers.into_iter().map(Controller::from).collect())
    }

    fn try_realize_actions(
        &self,
        connection: &mut <C::LightingServer as LightingServer>::Connection,
        controller_index: usize,
        controller_configuration: &ControllerConfiguration,
    ) -> Result<(), Error> {
        for action in controller_configuration.actions() {
            let realization = match action {
                Action::ZoneResize { zone_index, size } => {
                    connection.try_resize_zone(controller_index, *zone_index, *size)
                }
                Action::ModeUpdate {
                    mode_index,
                    settings,
                } => {
                    let mode_settings = ModeSettings::from(settings.clone());
                    connection.try_update_mode(controller_index, *mode_index, &mode_settings)
                }
                Action::ColorUpdate { colors } => {
                    let led_colors: Vec<Color> = colors.iter().copied().map(Color::from).collect();
                    connection.try_update_colors(controller_index, &led_colors)
                }
                Action::Pause { duration } => {
                    self.pause.pause(*duration);
                    Ok(())
                }
            };
            realization.map_err(|error| Error::Request {
                description: error.to_string(),
            })?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use std::cell::RefCell;
    use std::rc::Rc;

    use crate::color::Color;
    use crate::configuration::parts::ConfigurationParts;
    use crate::controller::parts::ControllerParts;
    use crate::controller_identity::ControllerIdentity;
    use crate::controller_identity::parts::ControllerIdentityParts;
    use crate::device::Device;
    use crate::device::parts::DeviceParts;
    use crate::look::Look;
    use crate::look::parts::LookParts;
    use crate::mode::Mode;
    use crate::mode::parts::ModeParts;
    use crate::percentage::Percentage;
    use crate::range::Range;
    use crate::range::parts::RangeParts;
    use crate::server_address::parts::ServerAddressParts;

    use super::BrightnessAdjustment;
    use super::Error;
    use super::Finding;
    use super::Lighting;
    use super::LightingParts;
    use super::LightingState;
    use super::ServerAddress;
    use crate::appearance::Appearance;
    use crate::completion::Completion;
    use crate::configuration::Configuration;
    use crate::fixture::composition::Composition as FixtureComposition;
    use crate::fixture::configuration_source::ConfigurationSource as FixtureSource;
    use crate::fixture::lighting_server::LightingServer as FixtureServer;
    use crate::fixture::lighting_server::parts::LightingServerParts;
    use crate::fixture::pause::Pause as FixturePause;
    use crate::fixture::reachability::Reachability;
    use crate::fixture::server_record::ServerRecord;
    use crate::fixture::state_store::StateStore as FixtureStore;
    use crate::lighting_state::parts::LightingStateParts;
    use crate::value_error::ValueError;

    fn memory_controller() -> ControllerParts {
        let brightness_range = Range::from(RangeParts {
            minimum: 0,
            maximum: 100,
        });
        let wave = Mode::from(ModeParts {
            name: "Rainbow Wave".to_owned(),
            brightness_range: Some(brightness_range),
            ..ModeParts::default()
        });
        let off = Mode::from(ModeParts {
            name: "Off".to_owned(),
            ..ModeParts::default()
        });
        ControllerParts {
            name: "DRAM".to_owned(),
            modes: vec![off, wave],
            led_colors: vec![Color::BLACK; 4],
            ..ControllerParts::default()
        }
    }

    fn memory_device() -> Device {
        let identity = ControllerIdentity::from(ControllerIdentityParts {
            name: "DRAM".to_owned(),
            serial: None,
        });
        let illumination = Look::from(LookParts {
            effect: "Rainbow Wave".to_owned(),
            colors: Vec::new(),
            speed: None,
            brightness: None,
            direction: None,
        });
        Device::from(DeviceParts {
            identity,
            illumination,
            darkness: None,
            zone_sizes: Vec::new(),
        })
    }

    fn server_record() -> Rc<RefCell<ServerRecord>> {
        let controllers = vec![memory_controller()];
        let record = ServerRecord::from(controllers);
        Rc::new(RefCell::new(record))
    }

    fn lighting(
        reachability: Reachability,
        state: LightingState,
        record: &Rc<RefCell<ServerRecord>>,
    ) -> Lighting<FixtureComposition> {
        let server = ServerAddress::from(ServerAddressParts {
            host: "127.0.0.1".to_owned(),
            port: 6742,
        });
        let configuration = Configuration::from(ConfigurationParts {
            servers: vec![server],
            devices: vec![memory_device()],
        });
        let server_parts = LightingServerParts {
            reachability,
            record: Rc::clone(record),
        };
        let parts = LightingParts {
            configuration_source: FixtureSource::from(configuration),
            state_store: FixtureStore::from(state),
            server: FixtureServer::from(server_parts),
            pause: FixturePause,
        };
        Lighting::from(parts)
    }

    fn try_create_darkness_state() -> Result<LightingState, ValueError> {
        let brightness = Percentage::try_from(40)?;
        Ok(LightingState::from(LightingStateParts {
            appearance: Appearance::Darkness,
            brightness,
        }))
    }

    #[test]
    fn switching_on_sets_the_look_of_every_device_at_the_brightness_of_the_state()
    -> Result<(), Box<dyn core::error::Error>> {
        let state = try_create_darkness_state()?;
        let record = server_record();
        let lighting = lighting(Reachability::Reachable, state, &record);

        let outcome = lighting.try_switch_on()?;

        let requests = record.borrow().requests().to_vec();
        assert_eq!(requests, vec!["mode 0 1 Some(40)".to_owned()]);
        assert_eq!(outcome.state().appearance(), Appearance::Illumination);
        assert_eq!(outcome.completion(), Completion::Entirety);
        Ok(())
    }

    #[test]
    fn switching_off_without_a_look_of_darkness_sets_the_off_mode()
    -> Result<(), Box<dyn core::error::Error>> {
        let record = server_record();
        let lighting = lighting(Reachability::Reachable, LightingState::default(), &record);

        let outcome = lighting.try_switch_off()?;

        let requests = record.borrow().requests().to_vec();
        assert_eq!(requests, vec!["mode 0 0 None".to_owned()]);
        assert_eq!(outcome.state().appearance(), Appearance::Darkness);
        Ok(())
    }

    #[test]
    fn a_server_that_refuses_every_attempt_is_an_omission() -> Result<(), Error> {
        let record = server_record();
        let lighting = lighting(Reachability::Unreachable, LightingState::default(), &record);

        let outcome = lighting.try_switch_on()?;

        let omission = Finding::Omission {
            server: "127.0.0.1:6742".to_owned(),
            controller_names: Vec::new(),
        };
        assert_eq!(outcome.completion(), Completion::Omission);
        assert_eq!(outcome.findings().last(), Some(&omission));
        Ok(())
    }

    #[test]
    fn a_change_of_brightness_in_darkness_only_stores_the_brightness()
    -> Result<(), Box<dyn core::error::Error>> {
        let state = try_create_darkness_state()?;
        let record = server_record();
        let lighting = lighting(Reachability::Reachable, state, &record);
        let adjustment = BrightnessAdjustment::try_from("+20")?;

        let outcome = lighting.try_adjust_brightness(adjustment)?;

        let requests = record.borrow().requests().to_vec();
        assert_eq!(requests, Vec::<String>::new());
        assert_eq!(outcome.state().brightness().value(), 60);
        Ok(())
    }
}
