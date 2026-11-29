# Eudev

The adapter `eudev` of the port `services.device_manager`. While the system starts, it starts the
daemon of eudev, triggers an event for every device, and waits until every event is settled.
