#include <dlfcn.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>

typedef int (*sleep_function)(clockid_t, int, const struct timespec *,
                              struct timespec *);
typedef int (*reading_function)(clockid_t, struct timespec *);
typedef int (*opening_function)(const char *, int, ...);

enum {
  START_SECONDS = 1000,
  NANOSECONDS = 1000000000,
  SHORTEST_PAUSE = 200000000,
};

static pthread_mutex_t clock_lock = PTHREAD_MUTEX_INITIALIZER;
static struct timespec simulated_time = {.tv_sec = START_SECONDS};

static void record_time(void) {
  FILE *target = fopen(getenv("SIMULATED_TIME"), "w");
  if (target == NULL) {
    abort();
  }
  fprintf(target, "%lld\n", (long long)simulated_time.tv_sec - START_SECONDS);
  fclose(target);
}

int clock_gettime(clockid_t clock, struct timespec *reading) {
  if (clock == CLOCK_MONOTONIC) {
    pthread_mutex_lock(&clock_lock);
    *reading = simulated_time;
    pthread_mutex_unlock(&clock_lock);
    return 0;
  }
  reading_function system_reading =
      (reading_function)dlsym(RTLD_NEXT, "clock_gettime");
  return system_reading(clock, reading);
}

static int pause_time(clockid_t clock, int flags, const struct timespec *pause,
                      struct timespec *remainder) {
  if (flags == 0 && (pause->tv_sec >= 1 || pause->tv_nsec >= SHORTEST_PAUSE)) {
    pthread_mutex_lock(&clock_lock);
    simulated_time.tv_sec += pause->tv_sec;
    simulated_time.tv_nsec += pause->tv_nsec;
    if (simulated_time.tv_nsec >= NANOSECONDS) {
      simulated_time.tv_sec += 1;
      simulated_time.tv_nsec -= NANOSECONDS;
    }
    record_time();
    pthread_mutex_unlock(&clock_lock);
    return 0;
  }
  sleep_function system_sleep =
      (sleep_function)dlsym(RTLD_NEXT, "clock_nanosleep");
  return system_sleep(clock, flags, pause, remainder);
}

int clock_nanosleep(clockid_t clock, int flags, const struct timespec *pause,
                    struct timespec *remainder) {
  return pause_time(clock, flags, pause, remainder);
}

int nanosleep(const struct timespec *pause, struct timespec *remainder) {
  return pause_time(CLOCK_REALTIME, 0, pause, remainder);
}

static const char *simulated_path(const char *path) {
  if (strcmp(path, "/proc/net/route") == 0) {
    return getenv("SIMULATED_ROUTES");
  }
  if (strcmp(path, "/sys/class/net/cable/flags") == 0) {
    return getenv("SIMULATED_FLAGS");
  }
  return path;
}

int open64(const char *path, int flags, ...) {
  va_list arguments;
  va_start(arguments, flags);
  mode_t mode = va_arg(arguments, mode_t);
  va_end(arguments);
  opening_function system_opening =
      (opening_function)dlsym(RTLD_NEXT, "open64");
  return system_opening(simulated_path(path), flags, mode);
}

ssize_t sendto(int descriptor, const void *packet, size_t length, int flags,
               const struct sockaddr *address, socklen_t address_length) {
  (void)descriptor;
  (void)flags;
  (void)address;
  (void)address_length;
  const unsigned char *bytes = packet;
  FILE *target = fopen(getenv("PACKET_FILE"), "a");
  if (target == NULL) {
    abort();
  }
  for (size_t position = 0; position < length; position += 1) {
    fprintf(target, "%02x", bytes[position]);
  }
  fputc('\n', target);
  fclose(target);
  return (ssize_t)length;
}
