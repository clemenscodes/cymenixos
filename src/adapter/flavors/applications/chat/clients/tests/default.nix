{ cymenixos }:
let
  clients = import ../. { inherit cymenixos; };
in
[
  {
    name = "every client of chat is an entry";
    outcome = clients.entry;
    expectation = "client";
  }
  {
    name = "a client of chat is a role of a user";
    outcome = map (marker: marker.name) clients.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the clients of chat";
    outcome = clients.presence.name;
    expectation = "option";
  }
  {
    name = "an adapter of a client of chat costs an activation";
    outcome = clients.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a client of chat offers the interface of an application";
    outcome =
      clients.interface == cymenixos.linux.structures.applications.interface;
    expectation = true;
  }
]
