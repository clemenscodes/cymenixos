mod error;

use std::io;
use std::io::Write;
use std::os::unix::net::UnixStream;
use std::process::Command;
use std::process::Stdio;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::closure_supply;

pub use error::Error;
use error::parts::ErrorParts;

const ARCHIVE_PROGRAM: &str = "tar";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ClosureSupply {
    socket: String,
}

impl From<String> for ClosureSupply {
    fn from(socket: String) -> Self {
        Self { socket }
    }
}

impl Layer for ClosureSupply {
    type Layer = InfrastructureLayer;
}

impl Adapter for ClosureSupply {}

impl Port for ClosureSupply {}

impl DrivenPort for ClosureSupply {}

fn supply_error(invocation: &str, description: &impl ToString) -> Error {
    Error::from(ErrorParts {
        invocation: invocation.to_owned(),
        description: description.to_string(),
    })
}

fn path_request(paths: &[String]) -> String {
    let mut request = String::new();
    for path in paths {
        request.push_str(path);
        request.push('\n');
    }
    request.push('\n');
    request
}

impl closure_supply::ClosureSupply for ClosureSupply {
    type Error = Error;

    fn try_supply_paths(&self, paths: &[String], root: &str) -> Result<(), Self::Error> {
        let socket = &self.socket;
        let mut stream =
            UnixStream::connect(socket).map_err(|error| supply_error(socket, &error))?;
        stream
            .write_all(path_request(paths).as_bytes())
            .map_err(|error| supply_error(socket, &error))?;
        let invocation = format!("{ARCHIVE_PROGRAM} --extract --directory {root}");
        let mut extraction = Command::new(ARCHIVE_PROGRAM)
            .args(["--extract", "--directory", root])
            .stdin(Stdio::piped())
            .spawn()
            .map_err(|error| supply_error(&invocation, &error))?;
        let mut extraction_input = extraction
            .stdin
            .take()
            .ok_or_else(|| supply_error(&invocation, &"no standard input"))?;
        let copy_result = io::copy(&mut stream, &mut extraction_input);
        drop(extraction_input);
        let status = extraction
            .wait()
            .map_err(|error| supply_error(&invocation, &error))?;
        if !status.success() {
            return Err(supply_error(&invocation, &status));
        }
        copy_result.map_err(|error| supply_error(socket, &error))?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_request_names_every_path_on_a_line_and_ends_with_an_empty_line() {
        let paths = vec![
            "/nix/store/a-first".to_owned(),
            "/nix/store/b-second".to_owned(),
        ];

        let request = path_request(&paths);

        assert_eq!(request, "/nix/store/a-first\n/nix/store/b-second\n\n");
    }
}
