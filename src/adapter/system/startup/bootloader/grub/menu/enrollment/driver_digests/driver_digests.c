#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { DRIVER_REGISTER = 2, SHA256_IDENTIFIER = 0x000b, SHA256_BYTES = 32 };
enum { SHA1_BYTES = 20, ALGORITHM_LIMIT = 16, READ_BYTES = 4096 };
enum { SPECIFICATION_HEADER_BYTES = 24 };

static const uint32_t application_event = 0x80000003;
static const uint32_t runtime_driver_event = 0x80000005;

struct reader {
  const uint8_t *bytes;
  size_t length;
  size_t position;
};

struct algorithm {
  uint16_t identifier;
  uint16_t size;
};

static void refuse(const char *reason) {
  fprintf(stderr, "error: driver-digests: %s\n", reason);
  exit(1);
}

static const uint8_t *take(struct reader *log, size_t length) {
  if (length > log->length - log->position) {
    refuse("the log of the firmware ends inside an event");
  }
  const uint8_t *start = log->bytes + log->position;
  log->position += length;
  return start;
}

static uint16_t take_short(struct reader *log) {
  const uint8_t *bytes = take(log, 2);
  return (uint16_t)(bytes[0] | bytes[1] << 8);
}

static uint32_t take_word(struct reader *log) {
  uint32_t low = take_short(log);
  return low | (uint32_t)take_short(log) << 16;
}

static size_t read_algorithms(struct reader *log, struct algorithm *algorithms) {
  take(log, 8 + SHA1_BYTES);
  struct reader header = {.length = take_word(log)};
  header.bytes = take(log, header.length);
  if (memcmp(take(&header, SPECIFICATION_HEADER_BYTES), "Spec ID Event03", 16) !=
      0) {
    refuse("the log of the firmware has no digests of SHA-256");
  }
  uint32_t count = take_word(&header);
  if (count > ALGORITHM_LIMIT) {
    refuse("the log of the firmware names too many algorithms");
  }
  for (uint32_t index = 0; index < count; index++) {
    algorithms[index].identifier = take_short(&header);
    algorithms[index].size = take_short(&header);
  }
  return count;
}

static size_t digest_size(const struct algorithm *algorithms, size_t count,
                          uint16_t identifier) {
  for (size_t index = 0; index < count; index++) {
    if (algorithms[index].identifier == identifier) {
      return algorithms[index].size;
    }
  }
  refuse("an event has a digest of an unknown algorithm");
  return 0;
}

static void print_driver(const uint8_t *digest) {
  if (digest == NULL) {
    refuse("a driver has no digest of SHA-256");
  }
  for (size_t index = 0; index < SHA256_BYTES; index++) {
    printf("%02x", digest[index]);
  }
  putchar('\n');
}

static void read_event(struct reader *log, const struct algorithm *algorithms,
                       size_t algorithm_count) {
  uint32_t register_index = take_word(log);
  uint32_t event_type = take_word(log);
  uint32_t digest_count = take_word(log);
  const uint8_t *driver_digest = NULL;
  for (uint32_t index = 0; index < digest_count; index++) {
    uint16_t identifier = take_short(log);
    const uint8_t *digest =
        take(log, digest_size(algorithms, algorithm_count, identifier));
    if (identifier == SHA256_IDENTIFIER) {
      driver_digest = digest;
    }
  }
  take(log, take_word(log));
  if (register_index == DRIVER_REGISTER && event_type >= application_event &&
      event_type <= runtime_driver_event) {
    print_driver(driver_digest);
  }
}

int main(int count, char **arguments) {
  if (count != 2) {
    refuse("expected the log of the firmware");
  }
  FILE *file = fopen(arguments[1], "rb");
  if (file == NULL) {
    refuse("the log of the firmware does not open");
  }
  struct reader log = {0};
  uint8_t *bytes = NULL;
  size_t part;
  do {
    bytes = realloc(bytes, log.length + READ_BYTES);
    if (bytes == NULL) {
      refuse("no memory");
    }
    part = fread(bytes + log.length, 1, READ_BYTES, file);
    log.length += part;
  } while (part > 0);
  fclose(file);
  log.bytes = bytes;
  struct algorithm algorithms[ALGORITHM_LIMIT];
  size_t algorithm_count = read_algorithms(&log, algorithms);
  while (log.position < log.length) {
    read_event(&log, algorithms, algorithm_count);
  }
  free(bytes);
  return 0;
}
