use lighting_core_lighting::controller::parts::ControllerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ServerRecord {
    controllers: Vec<ControllerParts>,
    requests: Vec<String>,
}

impl From<Vec<ControllerParts>> for ServerRecord {
    fn from(controllers: Vec<ControllerParts>) -> Self {
        Self {
            controllers,
            requests: Vec::new(),
        }
    }
}

impl ServerRecord {
    pub fn controllers(&self) -> &[ControllerParts] {
        &self.controllers
    }

    pub fn requests(&self) -> &[String] {
        &self.requests
    }

    pub fn maybe_controller_mut(&mut self, index: usize) -> Option<&mut ControllerParts> {
        self.controllers.get_mut(index)
    }

    pub fn record_request(&mut self, request: String) {
        self.requests.push(request);
    }
}
