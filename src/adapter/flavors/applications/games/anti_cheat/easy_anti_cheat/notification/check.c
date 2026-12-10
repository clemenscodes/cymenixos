#define _GNU_SOURCE
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

int sd_listen_fds(int environment_removal);
int sd_notify(int environment_removal, const char *state);
int sd_is_socket_unix(int descriptor, int socket_type, int listening, const char *path,
		      size_t path_length);

static int failure_count = 0;

static void expect_value(const char *name, long outcome, long expectation)
{
	if (outcome != expectation) {
		fprintf(stderr, "error: notification-check: %s: %ld, expected %ld\n", name, outcome,
			expectation);
		failure_count++;
	}
}

static int open_listener(const char *name)
{
	struct sockaddr_un address;
	size_t name_length = strlen(name);
	socklen_t address_length =
		(socklen_t)(offsetof(struct sockaddr_un, sun_path) + 1 + name_length);
	int listener = socket(AF_UNIX, SOCK_SEQPACKET, 0);

	memset(&address, 0, sizeof address);
	address.sun_family = AF_UNIX;
	memcpy(address.sun_path + 1, name, name_length);
	if (listener < 0 || bind(listener, (struct sockaddr *)&address, address_length) < 0 ||
	    listen(listener, 1) < 0) {
		perror("error: notification-check: listener");
		exit(1);
	}
	return listener;
}

int main(void)
{
	char process_text[32];
	static const char socket_path[] = "\0notification_check";
	int listener = open_listener("notification_check");

	if (dup2(listener, 3) < 0) {
		perror("error: notification-check: dup2");
		return 1;
	}
	snprintf(process_text, sizeof process_text, "%ld", (long)getpid());
	unsetenv("NOTIFY_SOCKET");
	expect_value("no descriptor without LISTEN_PID", sd_listen_fds(0), 0);
	setenv("LISTEN_PID", "1", 1);
	setenv("LISTEN_FDS", "1", 1);
	expect_value("no descriptor for another process", sd_listen_fds(0), 0);
	setenv("LISTEN_PID", process_text, 1);
	expect_value("one descriptor for this process", sd_listen_fds(0), 1);
	expect_value("the environment stays", getenv("LISTEN_FDS") != NULL, 1);
	expect_value("one descriptor before removal", sd_listen_fds(1), 1);
	expect_value("the environment is removed", getenv("LISTEN_FDS") == NULL, 1);
	expect_value("the listener is a unix socket of its name",
		     sd_is_socket_unix(3, SOCK_SEQPACKET, 1, socket_path, sizeof socket_path - 1),
		     1);
	expect_value("another name is refused",
		     sd_is_socket_unix(3, SOCK_SEQPACKET, 1, "\0other", 6), 0);
	expect_value("another type is refused",
		     sd_is_socket_unix(3, SOCK_STREAM, 1, socket_path, sizeof socket_path - 1), 0);
	expect_value("a closed descriptor is an error", sd_is_socket_unix(-1, 0, -1, NULL, 0) < 0,
		     1);
	expect_value("no notification without NOTIFY_SOCKET", sd_notify(0, "READY=1"), 0);
	if (failure_count != 0) {
		return 1;
	}
	printf("notification-check: 11 cases passed\n");
	return 0;
}
