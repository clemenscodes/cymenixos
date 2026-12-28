mod error;

use std::env;
use std::fs;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;

use rustix::fs::StatVfsMountFlags;
use rustix::fs::statvfs;
use rustix::mount::MountFlags;
use rustix::mount::mount_bind;
use rustix::mount::mount_remount;
use transition_application::package::Package;
use transition_application::package::PackageParts;
use transition_application::package::closure::Closure;
use transition_application::port::package_store;
use transition_application::port::package_store::ConfigurationOutput;
use transition_application::port::package_store::ConfigurationRequest;

pub use error::Error;
use error::parts::ErrorParts;

const READ_ONLY_FEATURE: &str = "read-only-local-store";
const READ_ONLY_STORE: &str = "local?read-only=true";
const STORE_DIRECTORY: &str = "/nix/store/";
const BUILD_PROGRAM_NAME: &str = "nom";
const LOCATION_VARIABLE: &str = "FLAKE";
const HOST_NAME_PATH: &str = "/etc/hostname";
const ATTRIBUTE_SEPARATOR: char = '#';
const CLOSURE_PROGRAM_NAME: &str = "nix";
const HASH_LENGTH: usize = 32;
const NAME_SEPARATOR: char = '-';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageStore;

impl From<()> for PackageStore {
    fn from((): ()) -> Self {
        Self
    }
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

fn package_name(store_path: &str) -> String {
    let base_name = store_path
        .strip_prefix(STORE_DIRECTORY)
        .unwrap_or(store_path);
    base_name
        .get(HASH_LENGTH + 1..)
        .unwrap_or(base_name)
        .to_owned()
}

fn package_version(name: &str) -> String {
    name.match_indices(NAME_SEPARATOR)
        .find_map(|(index, _)| {
            let remainder = name.get(index + 1..)?;
            let is_version = remainder
                .chars()
                .next()
                .is_some_and(|character| !character.is_alphabetic());
            is_version.then(|| remainder.to_owned())
        })
        .unwrap_or_default()
}

fn store_path(path: &str) -> String {
    if path.starts_with(STORE_DIRECTORY) {
        path.to_owned()
    } else {
        format!("{STORE_DIRECTORY}{path}")
    }
}

fn try_read_packages(document: &str) -> Result<Vec<Package>, Error> {
    let value: serde_json::Value = serde_json::from_str(document)
        .map_err(|source| error_factory(CLOSURE_PROGRAM_NAME, &source))?;
    let serde_json::Value::Object(paths) = value else {
        return Err(error_factory(CLOSURE_PROGRAM_NAME, &"no object of paths"));
    };
    let mut packages = Vec::with_capacity(paths.len());
    for (path, information) in paths {
        let source = store_path(&path);
        let references = information
            .get("references")
            .and_then(serde_json::Value::as_array)
            .ok_or_else(|| error_factory(&source, &"no references"))?
            .iter()
            .filter_map(serde_json::Value::as_str)
            .map(store_path)
            .collect();
        let name = package_name(&source);
        let version = package_version(&name);
        packages.push(Package::from(PackageParts {
            source,
            name,
            version,
            licenses: Vec::new(),
            references,
        }));
    }
    Ok(packages)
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

    fn try_read_closure(&self, paths: &[String]) -> Result<Closure, Self::Error> {
        let output = try_query_closure(paths, None)?;
        let output = if output.status.success() {
            output
        } else {
            try_query_closure(paths, Some(READ_ONLY_STORE))?
        };
        if !output.status.success() {
            let description = status_description(CLOSURE_PROGRAM_NAME, &output);
            return Err(error_factory(CLOSURE_PROGRAM_NAME, &description));
        }
        let document = String::from_utf8_lossy(&output.stdout);
        let packages = try_read_packages(&document)?;
        Ok(Closure::from(packages))
    }

    fn try_protect_store(&self) -> Result<(), Self::Error> {
        let store = STORE_DIRECTORY.trim_end_matches('/');
        let statistics = statvfs(store).map_err(|source| error_factory(store, &source))?;
        if statistics.f_flag.contains(StatVfsMountFlags::RDONLY) {
            return Ok(());
        }
        mount_bind(store, store).map_err(|source| error_factory(store, &source))?;
        mount_remount(store, MountFlags::BIND | MountFlags::RDONLY, "")
            .map_err(|source| error_factory(store, &source))
    }
}

fn try_query_closure(paths: &[String], maybe_store: Option<&str>) -> Result<Output, Error> {
    let mut command = Command::new(CLOSURE_PROGRAM_NAME);
    command.args([
        "--extra-experimental-features",
        "nix-command",
        "path-info",
        "--json",
        "--recursive",
    ]);
    if let Some(store) = maybe_store {
        command.args([
            "--extra-experimental-features",
            READ_ONLY_FEATURE,
            "--store",
            store,
        ]);
    }
    command.args(paths);
    command
        .output()
        .map_err(|source| error_factory(CLOSURE_PROGRAM_NAME, &source))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_version_of_a_package_starts_at_the_first_dash_before_no_letter() {
        let names = [
            "gcc-16.2.0-libgcc",
            "linux-pam-1.7.2",
            "etc-profile",
            "db-4.8.30",
        ];

        let versions: Vec<String> = names.iter().map(|name| package_version(name)).collect();

        assert_eq!(versions, ["16.2.0-libgcc", "1.7.2", "", "4.8.30"]);
    }

    #[test]
    fn a_closure_document_yields_every_path_with_its_name_and_references() -> Result<(), Error> {
        let document = r#"{"/nix/store/00fs4zz9c0jjcvs62wg39b91dydz7zqb-libidn2-2.3.8":
            {"references":["/nix/store/00fs4zz9c0jjcvs62wg39b91dydz7zqb-libidn2-2.3.8",
            "bx7jdvkba26sy20ryr4l617qqmzj9hff-libunistring-1.4.2"]}}"#;

        let packages = try_read_packages(document)?;

        let package = packages.first();
        assert_eq!(package.map(Package::name), Some("libidn2-2.3.8"));
        assert_eq!(package.map(Package::version), Some("2.3.8"));
        assert_eq!(
            package.map(Package::references),
            Some(
                [
                    "/nix/store/00fs4zz9c0jjcvs62wg39b91dydz7zqb-libidn2-2.3.8".to_owned(),
                    "/nix/store/bx7jdvkba26sy20ryr4l617qqmzj9hff-libunistring-1.4.2".to_owned(),
                ]
                .as_slice()
            )
        );
        Ok(())
    }

    #[test]
    fn a_location_without_an_attribute_names_the_machine_of_the_host_name() {
        let location = "/home/alice/machine";

        let reference = compose_reference(location, "nani");

        assert_eq!(reference, "/home/alice/machine#nani");
    }

    #[test]
    fn a_location_with_an_attribute_retains_it() {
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
