use std::process::Child;
use std::sync::Mutex;
use std::sync::MutexGuard;

use rustix::io::Errno;
use rustix::process::Pid;
use rustix::process::Signal;
use rustix::process::kill_process;

#[derive(Debug, Default)]
pub struct ChildRegistry {
    children: Mutex<Vec<Pid>>,
}

impl ChildRegistry {
    fn children(&self) -> MutexGuard<'_, Vec<Pid>> {
        match self.children.lock() {
            Ok(children) => children,
            Err(poisoned) => poisoned.into_inner(),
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

    pub fn stop_children(&self) {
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
