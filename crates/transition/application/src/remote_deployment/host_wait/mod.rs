use core::fmt;
use core::time::Duration;

use crate::Error;
use crate::port::activity_log::ActivityLog;
use crate::port::clock::Clock;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::remote_host::host_presence::HostPresence;
use crate::port::remote_host::probe_outcome::ProbeOutcome;
use crate::remote_deployment::remote_error;
use crate::storage::composition::StorageComposition;

const DEPARTURE_BOUND: Duration = Duration::from_secs(120);
const POWER_OFF_PAUSE: Duration = Duration::from_secs(15);
const ARRIVAL_BOUND: Duration = Duration::from_secs(600);
const ENDPOINT_BOUND: Duration = Duration::from_mins(15);
const SYSTEM_BOUND: Duration = Duration::from_mins(5);
const PROBE_PAUSE: Duration = Duration::from_secs(2);
const SOURCE_PROBES: u32 = 3;

fn last_line(text: &str) -> &str {
    text.trim().lines().last().unwrap_or_default()
}

pub(super) struct HostWait<'ports, C: StorageComposition> {
    pub remote_host: &'ports C::RemoteHost,
    pub clock: &'ports C::Clock,
    pub activity_log: &'ports C::ActivityLog,
}

impl<C: StorageComposition> HostWait<'_, C> {
    fn note(&self, event: &impl fmt::Display) {
        self.activity_log
            .record(&format!("cymenixos: deployment: {event}"));
    }

    fn elapsed_time(&self, start: Duration) -> Duration {
        self.clock.elapsed_time().saturating_sub(start)
    }

    fn report(&self, event: &str, start: Duration) {
        let seconds = self.elapsed_time(start).as_secs();
        self.note(&format!("{event} ({seconds}s)"));
    }

    pub fn try_retain_source_keys(&self, address: &RemoteAddress) -> Result<(), Error> {
        let phase = "image start";
        let mut probe_count = 1;
        loop {
            let outcome = self
                .remote_host
                .try_retain_source_keys(address)
                .map_err(|error| remote_error(phase, &error))?;
            match outcome {
                ProbeOutcome::Answer(()) => return Ok(()),
                ProbeOutcome::Absence(absence) if probe_count == SOURCE_PROBES => {
                    return Err(remote_error(phase, &absence));
                }
                ProbeOutcome::Absence(_) => {}
            }
            probe_count += 1;
            self.clock.pause(PROBE_PAUSE);
        }
    }

    fn try_await_departure(
        &self,
        try_read_presence: &dyn Fn() -> Result<HostPresence, Error>,
        absence_error: &dyn Fn() -> Error,
    ) -> Result<(), Error> {
        let start = self.clock.elapsed_time();
        while try_read_presence()? == HostPresence::Presence {
            if self.elapsed_time(start) > DEPARTURE_BOUND {
                return Err(absence_error());
            }
            self.clock.pause(PROBE_PAUSE);
        }
        Ok(())
    }

    fn try_await_source_departure(&self, address: &RemoteAddress) -> Result<(), Error> {
        let phase = "image session";
        let start = self.clock.elapsed_time();
        self.try_await_departure(
            &|| {
                self.remote_host
                    .try_read_source_presence(address)
                    .map_err(|error| remote_error(phase, &error))
            },
            &|| {
                remote_error(
                    phase,
                    &"start: the running system never stopped, \
                      so the system in memory did not start",
                )
            },
        )?;
        self.report("running system stopped", start);
        Ok(())
    }

    pub fn try_await_image(&self, address: &RemoteAddress) -> Result<(), Error> {
        let phase = "image session";
        self.try_await_source_departure(address)?;
        let start = self.clock.elapsed_time();
        while let ProbeOutcome::Absence(absence) = self
            .remote_host
            .try_probe_image(address)
            .map_err(|error| remote_error(phase, &error))?
        {
            if self.elapsed_time(start) > ARRIVAL_BOUND {
                let description = format!(
                    "{}: the system in memory never answered with its seeded key: {}",
                    absence.program, absence.report
                );
                return Err(remote_error(phase, &description));
            }
            self.clock.pause(PROBE_PAUSE);
        }
        self.remote_host
            .try_check_image_generation(address)
            .map_err(|error| remote_error(phase, &error))?;
        self.report("system in memory answers", start);
        Ok(())
    }

    pub fn try_power_off(&self, address: &RemoteAddress) -> Result<(), Error> {
        let phase = "power off";
        self.remote_host
            .try_power_off(address)
            .map_err(|error| remote_error(phase, &error))?;
        let start = self.clock.elapsed_time();
        self.try_await_departure(
            &|| {
                self.remote_host
                    .try_read_presence(address)
                    .map_err(|error| remote_error(phase, &error))
            },
            &|| {
                remote_error(
                    phase,
                    &"power off: the system in memory never stopped answering",
                )
            },
        )?;
        self.report("system in memory stopped", start);
        self.clock.pause(POWER_OFF_PAUSE);
        self.report("machine powered off", start);
        Ok(())
    }

    pub fn try_await_endpoint(&self, address: &RemoteAddress) -> Result<String, Error> {
        let phase = "endpoint";
        let start = self.clock.elapsed_time();
        self.note(&"waits for the endpoint of the unlocking after the restart");
        let mut former_line = String::new();
        loop {
            let outcome = self
                .remote_host
                .try_probe_endpoint(address)
                .map_err(|error| remote_error(phase, &error))?;
            let absence = match outcome {
                ProbeOutcome::Answer(challenge) => {
                    self.report("endpoint answers", start);
                    return Ok(challenge);
                }
                ProbeOutcome::Absence(absence) => absence,
            };
            let line = last_line(&absence.report);
            if line != former_line && !line.is_empty() {
                self.note(&format!("the endpoint does not answer yet: {line}"));
            }
            line.clone_into(&mut former_line);
            self.clock.pause(PROBE_PAUSE);
            if self.elapsed_time(start) >= ENDPOINT_BOUND {
                let description = format!(
                    "{}: no endpoint answered: {}",
                    absence.program,
                    absence.report.trim()
                );
                return Err(remote_error(phase, &description));
            }
        }
    }

    pub fn try_await_admission(&self, address: &RemoteAddress) -> Result<(), Error> {
        let phase = "shell";
        let start = self.clock.elapsed_time();
        self.note(&format!(
            "waits for the system of {} to admit {}",
            address.host,
            self.remote_host.account()
        ));
        while let ProbeOutcome::Absence(absence) = self
            .remote_host
            .try_probe_admission(address)
            .map_err(|error| remote_error(phase, &error))?
        {
            if self.elapsed_time(start) >= SYSTEM_BOUND {
                let description = format!(
                    "{}: the system admits nobody: {}",
                    absence.program,
                    absence.report.trim()
                );
                return Err(remote_error(phase, &description));
            }
            self.clock.pause(PROBE_PAUSE);
        }
        self.report("system answers", start);
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::activity_log::ActivityLogFixture;
    use crate::fixture::clock::ClockFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::remote_host::RemoteHostFixture;

    #[derive(Default)]
    struct WaitFixture {
        remote_host: RemoteHostFixture,
        clock: ClockFixture,
        activity_log: ActivityLogFixture,
    }

    impl WaitFixture {
        fn silent(phase: &str, probes: u32) -> Self {
            let fixture = Self::default();
            fixture.remote_host.set_silence(phase, probes);
            fixture
        }

        fn wait(&self) -> HostWait<'_, CompositionFixture> {
            HostWait {
                remote_host: &self.remote_host,
                clock: &self.clock,
                activity_log: &self.activity_log,
            }
        }

        fn seconds(&self) -> u64 {
            self.clock.elapsed_time().as_secs()
        }

        fn events(&self) -> Vec<String> {
            self.activity_log
                .lines()
                .iter()
                .map(|line| line.replace("cymenixos: deployment: ", ""))
                .collect()
        }
    }

    fn address() -> RemoteAddress {
        RemoteAddress {
            host: "oro".to_owned(),
            port: 22,
        }
    }

    fn description(outcome: Result<(), Error>) -> String {
        outcome
            .err()
            .map_or_else(String::new, |error| error.to_string())
    }

    #[test]
    fn the_keys_of_the_source_are_asked_three_times() {
        let answering = WaitFixture::silent("source keys", 2);
        let silent = WaitFixture::silent("source keys", 3);

        let retention = answering.wait().try_retain_source_keys(&address());
        let refusal = silent.wait().try_retain_source_keys(&address());

        assert_eq!(retention, Ok(()));
        assert_eq!(answering.seconds(), 4);
        assert_eq!(silent.seconds(), 4);
        assert_eq!(
            description(refusal),
            "deployment image start: probe: source keys silent"
        );
    }

    #[test]
    fn the_image_is_probed_only_once_the_source_stopped() {
        let fixture = WaitFixture::silent("source", 3);
        fixture.remote_host.set_silence("image", 5);

        let arrival = fixture.wait().try_await_image(&address());

        assert_eq!(arrival, Ok(()));
        assert_eq!(
            fixture.events(),
            [
                "running system stopped (6s)",
                "system in memory answers (10s)"
            ]
        );
    }

    #[test]
    fn a_source_that_never_stops_ends_the_wait_after_its_bound() {
        let fixture = WaitFixture::silent("source", u32::MAX);

        let refusal = fixture.wait().try_await_image(&address());

        assert_eq!(fixture.seconds(), 122);
        assert_eq!(
            description(refusal),
            "deployment image session: start: the running system never stopped, \
             so the system in memory did not start"
        );
        assert_eq!(fixture.events(), Vec::<String>::new());
    }

    #[test]
    fn an_image_that_never_answers_ends_the_wait_with_its_last_report() {
        let fixture = WaitFixture::silent("image", u32::MAX);

        let refusal = fixture.wait().try_await_image(&address());

        assert_eq!(fixture.seconds(), 602);
        assert_eq!(
            description(refusal),
            "deployment image session: probe: the system in memory never answered \
             with its seeded key: image silent"
        );
    }

    #[test]
    fn a_machine_is_off_a_pause_after_its_image_stopped() {
        let fixture = WaitFixture::silent("presence", 3);

        let departure = fixture.wait().try_power_off(&address());

        assert_eq!(departure, Ok(()));
        assert_eq!(
            fixture.events(),
            ["system in memory stopped (6s)", "machine powered off (21s)"]
        );
    }

    #[test]
    fn an_image_that_never_stops_ends_the_wait_after_its_bound() {
        let fixture = WaitFixture::silent("presence", u32::MAX);

        let refusal = fixture.wait().try_power_off(&address());

        assert_eq!(fixture.seconds(), 122);
        assert_eq!(
            description(refusal),
            "deployment power off: power off: the system in memory never stopped answering"
        );
    }

    #[test]
    fn a_complaint_of_the_endpoint_is_noted_once() {
        let fixture = WaitFixture::silent("endpoint", 4);
        fixture.remote_host.set_challenge("oro c2FsdA==");

        let challenge = fixture.wait().try_await_endpoint(&address());

        assert_eq!(challenge, Ok("oro c2FsdA==".to_owned()));
        assert_eq!(
            fixture.events(),
            [
                "waits for the endpoint of the unlocking after the restart",
                "the endpoint does not answer yet: endpoint silent",
                "endpoint answers (8s)",
            ]
        );
    }

    #[test]
    fn an_endpoint_that_never_answers_ends_the_wait_at_its_bound() {
        let fixture = WaitFixture::silent("endpoint", u32::MAX);

        let refusal = fixture.wait().try_await_endpoint(&address()).map(drop);

        assert_eq!(fixture.seconds(), 900);
        assert_eq!(
            description(refusal),
            "deployment endpoint: probe: no endpoint answered: endpoint silent"
        );
    }

    #[test]
    fn a_system_that_admits_nobody_ends_the_wait_at_its_bound() {
        let fixture = WaitFixture::silent("admission", u32::MAX);

        let refusal = fixture.wait().try_await_admission(&address());

        assert_eq!(fixture.seconds(), 300);
        assert_eq!(
            description(refusal),
            "deployment shell: probe: the system admits nobody: admission silent"
        );
    }
}
