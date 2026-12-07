pub mod arguments;

use std::io::Write as _;
use std::process::ExitCode;

use plan_adapter_program_runner_child_process::kernel_log_relay::KernelLogRelay;
use plan_adapter_program_runner_child_process::kernel_log_relay::parts::KernelLogRelayParts;

use arguments::Arguments;

pub struct KernelLog {
    relay: KernelLogRelay,
}

impl From<Arguments> for KernelLog {
    fn from(arguments: Arguments) -> Self {
        let program_name = arguments.program_name().to_owned();
        let relay = KernelLogRelay::from(KernelLogRelayParts { program_name });
        Self { relay }
    }
}

impl KernelLog {
    #[must_use]
    pub fn exit_code(&self) -> ExitCode {
        match self.relay.try_relay_standard_input() {
            Ok(()) => ExitCode::SUCCESS,
            Err(error) => {
                writeln!(std::io::stderr(), "error: cymenixos kernel-log: {error}").ok();
                ExitCode::FAILURE
            }
        }
    }
}
