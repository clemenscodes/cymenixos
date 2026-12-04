pub mod parts;

use core::fmt;

use crate::Error;
use crate::composition::Composition;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::remote_host::RemoteInstallation;
use crate::storage::secret_placement::SecretPlacement;
use parts::RemoteDeploymentParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeploymentRequest {
    pub address: RemoteAddress,
    pub image: String,
    pub image_secrets: Vec<SecretPlacement>,
    pub installation: RemoteInstallation,
}

pub struct RemoteDeployment<C: Composition> {
    remote_host: C::RemoteHost,
}

impl<C: Composition> From<RemoteDeploymentParts<C>> for RemoteDeployment<C> {
    fn from(parts: RemoteDeploymentParts<C>) -> Self {
        let RemoteDeploymentParts { remote_host } = parts;
        Self { remote_host }
    }
}

fn remote_error(step: &str, description: &impl fmt::Display) -> Error {
    Error::RemoteHost {
        step: step.to_owned(),
        description: description.to_string(),
    }
}

impl<C: Composition> RemoteDeployment<C> {
    pub fn try_deploy(&self, request: &DeploymentRequest) -> Result<(), Error> {
        let DeploymentRequest {
            address,
            image,
            image_secrets,
            installation,
        } = request;
        let host = &self.remote_host;
        host.try_send_image(address, image)
            .map_err(|error| remote_error("image transfer", &error))?;
        if !image_secrets.is_empty() {
            host.try_send_image_secrets(address, image_secrets)
                .map_err(|error| remote_error("image secrets", &error))?;
        }
        host.try_start_image(address)
            .map_err(|error| remote_error("image start", &error))?;
        host.try_await_image(address)
            .map_err(|error| remote_error("image session", &error))?;
        host.try_send_closure(address, &installation.closure)
            .map_err(|error| remote_error("closure transfer", &error))?;
        host.try_install(address, installation)
            .map_err(|error| remote_error("installation", &error))?;
        host.try_restart(address)
            .map_err(|error| remote_error("restart", &error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::remote_host::RemoteHostFixture;

    fn request_factory() -> DeploymentRequest {
        DeploymentRequest {
            address: RemoteAddress {
                host: "192.0.2.1".to_owned(),
                port: 22,
            },
            image: "/nix/store/a-image/memory.tar".to_owned(),
            image_secrets: Vec::new(),
            installation: RemoteInstallation {
                generation: "/nix/store/a-generation".to_owned(),
                closure: "/nix/store/a-closure".to_owned(),
                overwrites: vec!["disk-a".to_owned()],
                key_file: None,
                passphrase_file: None,
                secrets: Vec::new(),
            },
        }
    }

    fn deployment_factory(failing_step: Option<&str>) -> RemoteDeployment<CompositionFixture> {
        let remote_host = RemoteHostFixture::default();
        if let Some(step) = failing_step {
            remote_host.fail_at(step);
        }
        RemoteDeployment::from(RemoteDeploymentParts { remote_host })
    }

    #[test]
    fn a_deployment_starts_the_image_installs_and_restarts_in_order() {
        let deployment = deployment_factory(None);

        let outcome = deployment.try_deploy(&request_factory());

        assert_eq!(outcome, Ok(()));
        let expectation = vec![
            "image /nix/store/a-image/memory.tar to 192.0.2.1:22",
            "start 192.0.2.1:22",
            "session 192.0.2.1:22",
            "closure /nix/store/a-closure to 192.0.2.1:22",
            "installation /nix/store/a-generation over disk-a on 192.0.2.1:22",
            "restart 192.0.2.1:22",
        ];
        assert_eq!(deployment.remote_host.steps(), expectation);
    }

    #[test]
    fn a_deployment_with_image_secrets_sends_them_before_the_start() {
        let deployment = deployment_factory(None);
        let secret = SecretPlacement {
            source: "/home/owner/host_key".to_owned(),
            target: "/etc/ssh/ssh_host_ed25519_key".to_owned(),
        };
        let request = DeploymentRequest {
            image_secrets: vec![secret],
            ..request_factory()
        };

        let outcome = deployment.try_deploy(&request);

        assert_eq!(outcome, Ok(()));
        let steps = deployment.remote_host.steps();
        assert_eq!(
            steps.get(1).map(String::as_str),
            Some("image secrets /etc/ssh/ssh_host_ed25519_key to 192.0.2.1:22")
        );
        assert_eq!(steps.get(2).map(String::as_str), Some("start 192.0.2.1:22"));
    }

    #[test]
    fn a_failed_installation_leaves_the_image_running_without_restart() {
        let deployment = deployment_factory(Some("installation"));

        let outcome = deployment.try_deploy(&request_factory());

        let expectation = Err(Error::RemoteHost {
            step: "installation".to_owned(),
            description: "installation refused".to_owned(),
        });
        assert_eq!(outcome, expectation);
        let steps = deployment.remote_host.steps();
        assert_eq!(steps.len(), 5);
        assert!(!steps.iter().any(|step| step.starts_with("restart")));
    }

    #[test]
    fn an_image_that_never_answers_stops_before_the_closure() {
        let deployment = deployment_factory(Some("session"));

        let outcome = deployment.try_deploy(&request_factory());

        let expectation = Err(Error::RemoteHost {
            step: "image session".to_owned(),
            description: "session refused".to_owned(),
        });
        assert_eq!(outcome, expectation);
        assert_eq!(deployment.remote_host.steps().len(), 3);
    }
}
