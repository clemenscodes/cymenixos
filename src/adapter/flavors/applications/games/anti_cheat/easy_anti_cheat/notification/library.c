#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/un.h>
#include <unistd.h>

static const int first_descriptor = 3;

static void remove_listening_environment(void)
{
	unsetenv("LISTEN_PID");
	unsetenv("LISTEN_FDS");
	unsetenv("LISTEN_FDNAMES");
}

static int read_descriptor_count(void)
{
	const char *process_text = getenv("LISTEN_PID");
	const char *count_text = getenv("LISTEN_FDS");
	char *process_end = NULL;
	char *count_end = NULL;
	long process_identifier = 0;
	long descriptor_count = 0;

	if (process_text == NULL || count_text == NULL) {
		return 0;
	}
	process_identifier = strtol(process_text, &process_end, 10);
	if (*process_end != '\0' || process_identifier != (long)getpid()) {
		return 0;
	}
	descriptor_count = strtol(count_text, &count_end, 10);
	if (*count_end != '\0' || descriptor_count < 0 || descriptor_count > 1024) {
		return -EINVAL;
	}
	return (int)descriptor_count;
}

int sd_listen_fds(int environment_removal)
{
	int descriptor_count = read_descriptor_count();
	int descriptor = 0;

	for (descriptor = first_descriptor; descriptor < first_descriptor + descriptor_count;
	     descriptor++) {
		if (fcntl(descriptor, F_SETFD, FD_CLOEXEC) < 0) {
			descriptor_count = -errno;
			break;
		}
	}
	if (environment_removal) {
		remove_listening_environment();
	}
	return descriptor_count;
}

static int send_notification(const char *socket_text, const char *state)
{
	struct sockaddr_un address;
	size_t path_length = strlen(socket_text);
	socklen_t address_length = 0;
	ssize_t sent_length = 0;
	int error_number = 0;
	int descriptor = 0;

	memset(&address, 0, sizeof address);
	address.sun_family = AF_UNIX;
	if (path_length == 0 || path_length >= sizeof address.sun_path) {
		return -EINVAL;
	}
	memcpy(address.sun_path, socket_text, path_length);
	if (address.sun_path[0] == '@') {
		address.sun_path[0] = '\0';
	}
	address_length = (socklen_t)(offsetof(struct sockaddr_un, sun_path) + path_length);
	descriptor = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC, 0);
	if (descriptor < 0) {
		return -errno;
	}
	sent_length = sendto(descriptor, state, strlen(state), MSG_NOSIGNAL,
			     (struct sockaddr *)&address, address_length);
	error_number = errno;
	close(descriptor);
	if (sent_length < 0) {
		return -error_number;
	}
	return 1;
}

int sd_notify(int environment_removal, const char *state)
{
	const char *socket_text = getenv("NOTIFY_SOCKET");
	int result = 0;

	if (socket_text != NULL && state != NULL) {
		result = send_notification(socket_text, state);
	}
	if (environment_removal) {
		unsetenv("NOTIFY_SOCKET");
	}
	return result;
}

static int compare_socket_name(const struct sockaddr_un *address, socklen_t address_length,
			       const char *path, size_t path_length)
{
	size_t name_length = (size_t)address_length - offsetof(struct sockaddr_un, sun_path);

	if (path_length == 0) {
		path_length = strlen(path);
	}
	if (path[0] == '\0') {
		return name_length == path_length &&
		       memcmp(address->sun_path, path, path_length) == 0;
	}
	if (name_length < path_length) {
		return 0;
	}
	if (memcmp(address->sun_path, path, path_length) != 0) {
		return 0;
	}
	return name_length == path_length || address->sun_path[path_length] == '\0';
}

int sd_is_socket_unix(int descriptor, int socket_type, int listening, const char *path,
		      size_t path_length)
{
	struct stat status;
	struct sockaddr_un address;
	socklen_t address_length = sizeof address;
	socklen_t option_length = sizeof(int);
	int actual_type = 0;
	int accepting = 0;

	if (descriptor < 0) {
		return -EBADF;
	}
	if (fstat(descriptor, &status) < 0) {
		return -errno;
	}
	if (!S_ISSOCK(status.st_mode)) {
		return 0;
	}
	if (socket_type != 0) {
		if (getsockopt(descriptor, SOL_SOCKET, SO_TYPE, &actual_type, &option_length) < 0) {
			return -errno;
		}
		if (actual_type != socket_type) {
			return 0;
		}
	}
	if (listening >= 0) {
		option_length = sizeof(int);
		if (getsockopt(descriptor, SOL_SOCKET, SO_ACCEPTCONN, &accepting, &option_length) <
		    0) {
			return -errno;
		}
		if (!accepting != !listening) {
			return 0;
		}
	}
	memset(&address, 0, sizeof address);
	if (getsockname(descriptor, (struct sockaddr *)&address, &address_length) < 0) {
		return -errno;
	}
	if (address.sun_family != AF_UNIX) {
		return 0;
	}
	if (path == NULL) {
		return 1;
	}
	return compare_socket_name(&address, address_length, path, path_length);
}
