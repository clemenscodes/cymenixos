#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "simulated_step.h"

enum {
  SUCCESS = 0,
  TRANSMISSION_ERROR = -1,
  CANCELLATION = 0x2d,
  CREDENTIAL_ABSENCE = 0x2e,
  TOUCH_TIMEOUT = 0x2f,
};

struct device {
  char path[PATH_BYTES];
  atomic_int cancellation;
};

struct assertion {
  size_t secret_bytes;
  uint8_t secret[64];
};

static const char *device_name(const struct device *device) {
  const char *separator = strrchr(device->path, '/');
  return separator == NULL ? device->path : separator + 1;
}

void fido_init(int flags) { (void)flags; }

const char *fido_strerr(int code) {
  switch (code) {
  case CANCELLATION:
    return "FIDO_ERR_KEEPALIVE_CANCEL";
  case CREDENTIAL_ABSENCE:
    return "FIDO_ERR_NO_CREDENTIALS";
  case TOUCH_TIMEOUT:
    return "FIDO_ERR_USER_ACTION_TIMEOUT";
  default:
    return "FIDO_ERR_TX";
  }
}

struct device *fido_dev_new(void) { return calloc(1, sizeof(struct device)); }

void fido_dev_free(struct device **device) {
  free(*device);
  *device = NULL;
}

int fido_dev_open(struct device *device, const char *path) {
  snprintf(device->path, sizeof(device->path), "%s", path);
  if (access(path, R_OK) != 0) {
    return TRANSMISSION_ERROR;
  }
  return SUCCESS;
}

int fido_dev_close(struct device *device) {
  (void)device;
  return SUCCESS;
}

int fido_dev_cancel(struct device *device) {
  atomic_store(&device->cancellation, 1);
  return SUCCESS;
}

struct assertion *fido_assert_new(void) {
  return calloc(1, sizeof(struct assertion));
}

void fido_assert_free(struct assertion **assertion) {
  free(*assertion);
  *assertion = NULL;
}

int fido_assert_set_clientdata_hash(struct assertion *assertion,
                                    const uint8_t *hash, size_t length) {
  (void)assertion;
  (void)hash;
  return length == 32 ? SUCCESS : TRANSMISSION_ERROR;
}

int fido_assert_set_rp(struct assertion *assertion, const char *party) {
  (void)assertion;
  (void)party;
  return SUCCESS;
}

int fido_assert_set_extensions(struct assertion *assertion, int extensions) {
  (void)assertion;
  (void)extensions;
  return SUCCESS;
}

int fido_assert_set_hmac_salt(struct assertion *assertion, const uint8_t *salt,
                              size_t length) {
  (void)salt;
  assertion->secret_bytes = length;
  return SUCCESS;
}

int fido_dev_get_assert(struct device *device, struct assertion *assertion,
                        const char *pin) {
  (void)pin;
  const char *name = device_name(device);
  record_event("asked %s", name);
  struct step step = next_step(device->path);
  while (!step_arrival(&step)) {
    if (atomic_load(&device->cancellation)) {
      record_event("cancelled %s", name);
      return CANCELLATION;
    }
    usleep(POLL_MICROSECONDS);
  }
  if (strcmp(step.outcome, "secret") == 0) {
    memset(assertion->secret, name[0], sizeof(assertion->secret));
    record_event("answered %s", name);
    return SUCCESS;
  }
  if (strcmp(step.outcome, "absence") == 0) {
    record_event("absence %s", name);
    return CREDENTIAL_ABSENCE;
  }
  if (strcmp(step.outcome, "removal") == 0) {
    unlink(device->path);
    record_event("removed %s", name);
    return TRANSMISSION_ERROR;
  }
  record_event("untouched %s", name);
  return TOUCH_TIMEOUT;
}

size_t fido_assert_count(const struct assertion *assertion) {
  (void)assertion;
  return 1;
}

const uint8_t *fido_assert_hmac_secret_ptr(const struct assertion *assertion,
                                           size_t index) {
  (void)index;
  return assertion->secret;
}

size_t fido_assert_hmac_secret_len(const struct assertion *assertion,
                                   size_t index) {
  (void)index;
  return assertion->secret_bytes;
}
