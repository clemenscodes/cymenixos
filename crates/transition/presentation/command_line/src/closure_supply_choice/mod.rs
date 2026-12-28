pub mod error;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::closure_supply::ClosureSupply;
use transition_application::storage::closure_source::ClosureSource;

use error::Error;

pub enum ClosureSupplyChoice {
    Store {
        supply: transition_infrastructure_storage_closure_supply_store::ClosureSupply,
    },
    Socket {
        supply: transition_infrastructure_storage_closure_supply_socket::ClosureSupply,
    },
    Network {
        supply: transition_infrastructure_storage_closure_supply_network::ClosureSupply,
    },
}

impl From<&ClosureSource> for ClosureSupplyChoice {
    fn from(source: &ClosureSource) -> Self {
        match source {
            ClosureSource::Store => Self::Store { supply: ().into() },
            ClosureSource::Socket { path } => Self::Socket {
                supply: path.clone().into(),
            },
            ClosureSource::Network { derivation } => Self::Network {
                supply: derivation.clone().into(),
            },
        }
    }
}

impl Layer for ClosureSupplyChoice {
    type Layer = InfrastructureLayer;
}

impl Adapter for ClosureSupplyChoice {}

impl Port for ClosureSupplyChoice {}

impl DrivenPort for ClosureSupplyChoice {}

fn choice_error(error: &impl ToString) -> Error {
    Error::from(error.to_string())
}

impl ClosureSupply for ClosureSupplyChoice {
    type Error = Error;

    fn try_supply_paths(&self, paths: &[String], root: &str) -> Result<(), Self::Error> {
        match self {
            Self::Store { supply } => supply
                .try_supply_paths(paths, root)
                .map_err(|error| choice_error(&error)),
            Self::Socket { supply } => supply
                .try_supply_paths(paths, root)
                .map_err(|error| choice_error(&error)),
            Self::Network { supply } => supply
                .try_supply_paths(paths, root)
                .map_err(|error| choice_error(&error)),
        }
    }
}
