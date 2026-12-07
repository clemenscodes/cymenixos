use plan_application::port::error_report;
use std::fs::OpenOptions;
use std::io::Write as _;
use std::path::Path;
use std::process;

const KERNEL_LOG_PATH: &str = "/dev/kmsg";
const INIT_PROCESS: u32 = 1;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ErrorReport;

impl From<()> for ErrorReport {
    fn from((): ()) -> Self {
        Self
    }
}

fn kernel_log_presence() -> bool {
    let process_identifier = process::id();
    let kernel_log = Path::new(KERNEL_LOG_PATH);
    process_identifier == INIT_PROCESS && kernel_log.exists()
}

impl error_report::ErrorReport for ErrorReport {
    fn report_error(&self, step_name: &str, status_text: &str) {
        let line = format!("error: cymenixos plan: step {step_name} failed ({status_text})");
        if kernel_log_presence()
            && let Ok(mut kernel_log) = OpenOptions::new().write(true).open(KERNEL_LOG_PATH)
        {
            let record = format!("<3>{line}\n");
            kernel_log.write_all(record.as_bytes()).ok();
            return;
        }
        writeln!(std::io::stderr(), "{line}").ok();
    }
}
