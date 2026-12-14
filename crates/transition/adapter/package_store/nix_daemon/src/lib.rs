mod error;

use std::env;
use std::fs;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;

use transition_application::port::package_store;
use transition_application::port::package_store::ConfigurationOutput;
use transition_application::port::package_store::ConfigurationRequest;

pub use error::Error;
use error::parts::ErrorParts;

const PROGRAM_NAME: &str = "nix-store";
const STORE_DIRECTORY: &str = "/nix/store/";
const BUILD_PROGRAM_NAME: &str = "nom";
const LOCATION_VARIABLE: &str = "FLAKE";
const HOST_NAME_PATH: &str = "/etc/hostname";
const ATTRIBUTE_SEPARATOR: char = '#';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageStore;

impl From<()> for PackageStore {
    fn from((): ()) -> Self {
        Self
    }
}

fn compose_arguments(store_path: &str, root: &str) -> Vec<String> {
    let arguments = ["--realise", store_path, "--add-root", root];
    arguments.into_iter().map(str::to_owned).collect()
}

fn compose_reference(location: &str, host_name: &str) -> String {
    if location.contains(ATTRIBUTE_SEPARATOR) {
        return location.to_owned();
    }
    format!("{location}{ATTRIBUTE_SEPARATOR}{host_name}")
}

fn compose_build_arguments(reference: &str, link: &str, build_arguments: &[String]) -> Vec<String> {
    let arguments = [
        "build",
        reference,
        "--out-link",
        link,
        "--accept-flake-config",
    ];
    let mut composition: Vec<String> = arguments.into_iter().map(str::to_owned).collect();
    composition.extend_from_slice(build_arguments);
    composition
}

fn error_factory(path: &str, description: &impl ToString) -> Error {
    Error::from(ErrorParts {
        path: path.to_owned(),
        description: description.to_string(),
    })
}

fn status_description(program_name: &str, output: &Output) -> String {
    let error_output = String::from_utf8_lossy(&output.stderr);
    let error_text = error_output.trim_end();
    let status = output.status;
    let status_text = match status.code() {
        Some(code) => format!("exit {code}"),
        None => status.to_string(),
    };
    format!("{program_name} failed ({status_text}): {error_text}")
}

fn try_read_location(configuration: &ConfigurationRequest) -> Result<String, Error> {
    if let Some(location) = &configuration.location {
        return Ok(location.clone());
    }
    env::var(LOCATION_VARIABLE).map_err(|source| {
        let description = format!("{source}, no --flake");
        error_factory(LOCATION_VARIABLE, &description)
    })
}

fn try_read_host_name() -> Result<String, Error> {
    let text = fs::read_to_string(HOST_NAME_PATH)
        .map_err(|source| error_factory(HOST_NAME_PATH, &source))?;
    let host_name = text.trim().to_owned();
    Ok(host_name)
}

fn output_suffix(output: ConfigurationOutput) -> &'static str {
    match output {
        ConfigurationOutput::Generation => "",
        ConfigurationOutput::Closure => ".closure",
        ConfigurationOutput::MemoryImage => ".memory_image",
    }
}

fn try_read_reference(configuration: &ConfigurationRequest) -> Result<String, Error> {
    let location = try_read_location(configuration)?;
    let suffix = output_suffix(configuration.output);
    if location.contains(ATTRIBUTE_SEPARATOR) {
        return Ok(format!("{location}{suffix}"));
    }
    let host_name = try_read_host_name()?;
    let reference = compose_reference(&location, &host_name);
    Ok(format!("{reference}{suffix}"))
}

fn try_read_link_target(link: &str) -> Result<String, Error> {
    let target = fs::read_link(link).map_err(|source| error_factory(link, &source))?;
    let generation = target.display().to_string();
    Ok(generation)
}

impl package_store::PackageStore for PackageStore {
    type Error = Error;

    fn store_directory(&self) -> &'static str {
        STORE_DIRECTORY
    }

    fn try_realise_generation(&self, store_path: &str, root: &str) -> Result<String, Self::Error> {
        let arguments = compose_arguments(store_path, root);
        let mut command = Command::new(PROGRAM_NAME);
        command.args(arguments);
        command.env("NIX_REMOTE", "daemon");
        let output = command
            .output()
            .map_err(|source| error_factory(store_path, &source))?;
        if !output.status.success() {
            let description = status_description(PROGRAM_NAME, &output);
            return Err(error_factory(store_path, &description));
        }
        try_read_link_target(root)
    }

    fn try_realise_configuration(
        &self,
        configuration: &ConfigurationRequest,
    ) -> Result<String, Self::Error> {
        let reference = try_read_reference(configuration)?;
        let process_identifier = std::process::id();
        let temporary_directory = env::temp_dir();
        let link_path = temporary_directory.join(format!("cymenixos-{process_identifier}"));
        let link = link_path.display().to_string();
        let arguments = compose_build_arguments(&reference, &link, &configuration.build_arguments);
        let mut command = Command::new(BUILD_PROGRAM_NAME);
        command.args(arguments);
        command.stdin(Stdio::inherit());
        command.stdout(Stdio::inherit());
        command.stderr(Stdio::inherit());
        let status = command
            .status()
            .map_err(|source| error_factory(&reference, &source))?;
        if !status.success() {
            let description = format!("{BUILD_PROGRAM_NAME} failed ({status})");
            return Err(error_factory(&reference, &description));
        }
        let generation = try_read_link_target(&link)?;
        fs::remove_file(&link_path).map_err(|source| error_factory(&link, &source))?;
        Ok(generation)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_build_realises_the_store_path_and_roots_it_at_the_link() {
        let store_path = "/nix/store/c-home-alice.drv";
        let root = "/home/alice/.local/state/cymenixos/homes/home-1-link";

        let arguments = compose_arguments(store_path, root);

        assert_eq!(
            arguments,
            vec![
                "--realise".to_owned(),
                store_path.to_owned(),
                "--add-root".to_owned(),
                root.to_owned(),
            ]
        );
    }

    #[test]
    fn a_location_without_an_attribute_names_the_machine_of_the_host_name() {
        let location = "/home/alice/machine";

        let reference = compose_reference(location, "nani");

        assert_eq!(reference, "/home/alice/machine#nani");
    }

    #[test]
    fn a_location_with_an_attribute_keeps_it() {
        let location = "/home/alice/machine#amaru";

        let reference = compose_reference(location, "nani");

        assert_eq!(reference, "/home/alice/machine#amaru");
    }

    #[test]
    fn a_configuration_builds_through_nom_into_the_link_with_every_further_argument() {
        let build_arguments = vec!["--show-trace".to_owned()];

        let arguments = compose_build_arguments(
            "/home/alice/machine#nani",
            "/tmp/cymenixos-7",
            &build_arguments,
        );

        assert_eq!(
            arguments,
            vec![
                "build".to_owned(),
                "/home/alice/machine#nani".to_owned(),
                "--out-link".to_owned(),
                "/tmp/cymenixos-7".to_owned(),
                "--accept-flake-config".to_owned(),
                "--show-trace".to_owned(),
            ]
        );
    }
}
