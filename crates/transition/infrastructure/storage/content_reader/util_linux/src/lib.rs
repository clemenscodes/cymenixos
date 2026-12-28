mod block_device_document;
mod error;
mod probe_report;

use std::process::Command;
use std::process::Output;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::content_reader;
use transition_application::storage::declaration::device_path::DevicePath;
use transition_application::storage::loss::content::Content;
use transition_application::storage::loss::signature::Signature;

use block_device_document::BlockDeviceListDocument;

pub use error::Error;
use probe_report::ProbeReport;

const BLKID_PROGRAM: &str = "blkid";
const LSBLK_PROGRAM: &str = "lsblk";
const PROBE_OPTIONS: [&str; 3] = ["--probe", "--output", "export"];
const LIST_OPTIONS: [&str; 4] = [
    "--json",
    "--bytes",
    "--output",
    "PATH,SIZE,FSTYPE,LABEL,PTTYPE",
];
const SIGNATURE_ABSENCE_STATUS: i32 = 2;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ContentReader;

impl From<()> for ContentReader {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for ContentReader {
    type Layer = InfrastructureLayer;
}

impl Adapter for ContentReader {}

impl Port for ContentReader {}

impl DrivenPort for ContentReader {}

fn invocation_text(program: &str, arguments: &[&str]) -> String {
    let mut words = vec![program];
    words.extend_from_slice(arguments);
    words.join(" ")
}

fn status_error(invocation: String, output: &Output) -> Error {
    let status = match output.status.code() {
        Some(code) => code.to_string(),
        None => output.status.to_string(),
    };
    let standard_error = String::from_utf8_lossy(&output.stderr).trim().to_owned();
    Error::Status {
        invocation,
        status,
        standard_error,
    }
}

fn try_start_program(program: &str, arguments: &[&str]) -> Result<Output, Error> {
    Command::new(program)
        .args(arguments)
        .output()
        .map_err(|source| Error::Start {
            invocation: invocation_text(program, arguments),
            description: source.to_string(),
        })
}

impl content_reader::ContentReader for ContentReader {
    type Error = Error;

    fn try_read_signature(&self, device: &DevicePath) -> Result<Signature, Self::Error> {
        let mut arguments = PROBE_OPTIONS.to_vec();
        arguments.push(device.text());
        let output = try_start_program(BLKID_PROGRAM, &arguments)?;
        if output.status.code() == Some(SIGNATURE_ABSENCE_STATUS) {
            return Ok(Signature::Absence);
        }
        if !output.status.success() {
            let invocation = invocation_text(BLKID_PROGRAM, &arguments);
            return Err(status_error(invocation, &output));
        }
        let text = String::from_utf8_lossy(&output.stdout).into_owned();
        let report = ProbeReport::from(text);
        Ok(report.signature())
    }

    fn try_read_contents(&self, disk: &DevicePath) -> Result<Vec<Content>, Self::Error> {
        let mut arguments = LIST_OPTIONS.to_vec();
        arguments.push(disk.text());
        let invocation = invocation_text(LSBLK_PROGRAM, &arguments);
        let output = try_start_program(LSBLK_PROGRAM, &arguments)?;
        if !output.status.success() {
            return Err(status_error(invocation, &output));
        }
        let document: BlockDeviceListDocument =
            serde_json::from_slice(&output.stdout).map_err(|source| Error::Decode {
                invocation,
                description: source.to_string(),
            })?;
        Ok(document.contents())
    }
}
