#define _GNU_SOURCE
#include <errno.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

static const char program_name[] = "activation-check";
static const char socket_name[] = "easyanticheat_eos";
static const char request_text[] = "request";
static const char response_text[] = "response";

static int report_error(const char *event)
{
	fprintf(stderr, "error: %s: %s\n", program_name, event);
	return 1;
}

static int compare_variable(const char *name, const char *expectation)
{
	const char *value = getenv(name);

	return value != NULL && strcmp(value, expectation) == 0;
}

static int serve_connection(void)
{
	char process_text[32];
	char request[64];
	ssize_t request_length = 0;
	int connection = 0;

	snprintf(process_text, sizeof process_text, "%ld", (long)getpid());
	if (!compare_variable("LISTEN_FDS", "1") || !compare_variable("LISTEN_PID", process_text) ||
	    !compare_variable("LISTEN_FDNAMES", "easyanticheat_eos.socket") ||
	    !compare_variable("EAC_MODE_SERVICE", "1")) {
		return report_error("service environment differs from socket activation");
	}
	connection = accept(3, NULL, NULL);
	if (connection < 0) {
		return report_error("service accepts no connection on descriptor 3");
	}
	request_length = recv(connection, request, sizeof request, 0);
	if (request_length != (ssize_t)(sizeof request_text - 1) ||
	    memcmp(request, request_text, sizeof request_text - 1) != 0) {
		return report_error("service received no request");
	}
	if (send(connection, response_text, sizeof response_text - 1, 0) < 0) {
		return report_error("service sent no response");
	}
	close(connection);
	return 0;
}

static int request_response(void)
{
	struct sockaddr_un address;
	size_t name_length = sizeof socket_name - 1;
	socklen_t address_length =
		(socklen_t)(offsetof(struct sockaddr_un, sun_path) + 1 + name_length);
	struct timespec pause = {.tv_sec = 0, .tv_nsec = 100000000};
	char response[64];
	ssize_t response_length = 0;
	int attempt = 0;
	int client = -1;

	memset(&address, 0, sizeof address);
	address.sun_family = AF_UNIX;
	memcpy(address.sun_path + 1, socket_name, name_length);
	for (attempt = 0; attempt < 50; attempt++) {
		client = socket(AF_UNIX, SOCK_SEQPACKET, 0);
		if (client < 0) {
			return report_error("client has no socket");
		}
		if (connect(client, (struct sockaddr *)&address, address_length) == 0) {
			break;
		}
		close(client);
		client = -1;
		nanosleep(&pause, NULL);
	}
	if (client < 0) {
		return report_error("client reached no @easyanticheat_eos");
	}
	if (send(client, request_text, sizeof request_text - 1, 0) < 0) {
		return report_error("client sent no request");
	}
	response_length = recv(client, response, sizeof response, 0);
	close(client);
	if (response_length != (ssize_t)(sizeof response_text - 1) ||
	    memcmp(response, response_text, sizeof response_text - 1) != 0) {
		return report_error("client received no response");
	}
	return 0;
}

int main(int argument_count, char **arguments)
{
	if (argument_count == 2 && strcmp(arguments[1], "client") == 0) {
		return request_response();
	}
	return serve_connection();
}
