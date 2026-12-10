#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>

static const char program_name[] = "easy-anti-cheat-activation";
static const char socket_name[] = "easyanticheat_eos";
static const char socket_unit[] = "easyanticheat_eos.socket";
static const int service_descriptor = 3;
static const int pause_seconds = 1;

static void report_error(const char *event)
{
	fprintf(stderr, "error: %s: %s: %s\n", program_name, event, strerror(errno));
}

static int open_listener(void)
{
	struct sockaddr_un address;
	size_t name_length = sizeof socket_name - 1;
	socklen_t address_length = (socklen_t)(offsetof(struct sockaddr_un, sun_path) + 1 +
					       name_length);
	int listener = socket(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0);

	if (listener < 0) {
		report_error("socket");
		return -1;
	}
	memset(&address, 0, sizeof address);
	address.sun_family = AF_UNIX;
	memcpy(address.sun_path + 1, socket_name, name_length);
	if (bind(listener, (struct sockaddr *)&address, address_length) < 0) {
		report_error("bind @easyanticheat_eos");
		close(listener);
		return -1;
	}
	if (listen(listener, SOMAXCONN) < 0) {
		report_error("listen @easyanticheat_eos");
		close(listener);
		return -1;
	}
	return listener;
}

static void start_service(int listener, char *service_program, pid_t activation_process)
{
	char process_text[32];
	char *service_arguments[] = {service_program, NULL};

	if (prctl(PR_SET_PDEATHSIG, SIGTERM) < 0 || getppid() != activation_process) {
		_exit(126);
	}
	if (listener == service_descriptor) {
		if (fcntl(listener, F_SETFD, 0) < 0) {
			_exit(126);
		}
	} else if (dup2(listener, service_descriptor) < 0) {
		_exit(126);
	}
	snprintf(process_text, sizeof process_text, "%ld", (long)getpid());
	unsetenv("NOTIFY_SOCKET");
	if (setenv("LISTEN_PID", process_text, 1) < 0 || setenv("LISTEN_FDS", "1", 1) < 0 ||
	    setenv("LISTEN_FDNAMES", socket_unit, 1) < 0 ||
	    setenv("EAC_MODE_SERVICE", "1", 1) < 0) {
		_exit(126);
	}
	execv(service_program, service_arguments);
	report_error("exec");
	_exit(127);
}

static int await_connection(int listener)
{
	struct pollfd request = {.fd = listener, .events = POLLIN};

	while (poll(&request, 1, -1) < 0) {
		if (errno != EINTR) {
			report_error("poll @easyanticheat_eos");
			return -1;
		}
	}
	return 0;
}

static int await_service(pid_t service_process)
{
	int status = 0;

	while (waitpid(service_process, &status, 0) < 0) {
		if (errno != EINTR) {
			report_error("wait");
			return -1;
		}
	}
	if (WIFEXITED(status)) {
		printf("%s: service %ld ended with %d\n", program_name, (long)service_process,
		       WEXITSTATUS(status));
		fflush(stdout);
		return WEXITSTATUS(status);
	}
	printf("%s: service %ld ended by signal %d\n", program_name, (long)service_process,
	       WTERMSIG(status));
	fflush(stdout);
	return 128 + WTERMSIG(status);
}

int main(int argument_count, char **arguments)
{
	pid_t activation_process = getpid();
	pid_t service_process = 0;
	int listener = 0;

	if (argument_count != 2) {
		fprintf(stderr, "error: %s: expected the program of the service\n", program_name);
		return 2;
	}
	listener = open_listener();
	if (listener < 0) {
		return 1;
	}
	printf("%s: listening on @%s\n", program_name, socket_name);
	fflush(stdout);
	for (;;) {
		if (await_connection(listener) < 0) {
			return 1;
		}
		service_process = fork();
		if (service_process < 0) {
			report_error("fork");
			return 1;
		}
		if (service_process == 0) {
			start_service(listener, arguments[1], activation_process);
		}
		printf("%s: service %ld started\n", program_name, (long)service_process);
		fflush(stdout);
		if (await_service(service_process) != 0) {
			sleep(pause_seconds);
		}
	}
}
