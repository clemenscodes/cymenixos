use std::process::Child;
use std::sync::Arc;
use std::sync::Mutex;
use std::sync::MutexGuard;

use fido_device::Device;
use rustix::io::Errno;
use rustix::process::Pid;
use rustix::process::Signal;
use rustix::process::kill_process;
use transition_application::card::race_decision::RaceDecision;

pub struct ChildRegistry {
    children: Mutex<Vec<Pid>>,
    devices: Mutex<Vec<Arc<Device>>>,
    decision: Mutex<RaceDecision>,
}

impl Default for ChildRegistry {
    fn default() -> Self {
        Self {
            children: Mutex::new(Vec::new()),
            devices: Mutex::new(Vec::new()),
            decision: Mutex::new(RaceDecision::Open),
        }
    }
}

impl ChildRegistry {
    fn children(&self) -> MutexGuard<'_, Vec<Pid>> {
        match self.children.lock() {
            Ok(children) => children,
            Err(poisoned) => poisoned.into_inner(),
        }
    }

    fn decision_guard(&self) -> MutexGuard<'_, RaceDecision> {
        match self.decision.lock() {
            Ok(decision) => decision,
            Err(poisoned) => poisoned.into_inner(),
        }
    }

    fn devices(&self) -> MutexGuard<'_, Vec<Arc<Device>>> {
        match self.devices.lock() {
            Ok(devices) => devices,
            Err(poisoned) => poisoned.into_inner(),
        }
    }

    pub fn insert_device(&self, device: &Arc<Device>) -> RaceDecision {
        self.devices().push(Arc::clone(device));
        self.decision()
    }

    pub fn remove_device(&self, device: &Arc<Device>) {
        self.devices()
            .retain(|registered| !Arc::ptr_eq(registered, device));
    }

    pub fn cancel_devices(&self) {
        let devices = self.devices().clone();
        for device in devices {
            if let Err(error) = device.try_cancel() {
                eprintln!("cymenixos: a FIDO2 request was not cancelled: {error}");
            }
        }
    }

    pub fn insert(&self, child: &Child) -> Pid {
        let pid = Pid::from_child(child);
        self.children().push(pid);
        pid
    }

    pub fn remove(&self, pid: Pid) {
        self.children().retain(|registered| *registered != pid);
    }

    pub fn open_race(&self) {
        *self.decision_guard() = RaceDecision::Open;
    }

    #[must_use]
    pub fn decision(&self) -> RaceDecision {
        *self.decision_guard()
    }

    pub fn stop_children(&self) {
        *self.decision_guard() = RaceDecision::Closed;
        self.cancel_devices();
        let children = self.children().clone();
        for child in children {
            match kill_process(child, Signal::TERM) {
                Ok(()) => {}
                Err(error) if error == Errno::SRCH => {}
                Err(error) => eprintln!("cymenixos: FIDO2 program {child:?} not stopped: {error}"),
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_race_that_stopped_its_children_waits_for_no_card_any_more() {
        let registry = ChildRegistry::default();

        registry.stop_children();

        assert_eq!(registry.decision(), RaceDecision::Closed);
    }

    #[test]
    fn a_new_race_waits_again() {
        let registry = ChildRegistry::default();
        registry.stop_children();

        registry.open_race();

        assert_eq!(registry.decision(), RaceDecision::Open);
    }
}
