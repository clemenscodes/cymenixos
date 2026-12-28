#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum {
  PATH_BYTES = 512,
  TEXT_BYTES = 256,
  JOURNAL_BYTES = 65536,
  POLL_MICROSECONDS = 20000,
};

struct step {
  char condition[TEXT_BYTES];
  char outcome[TEXT_BYTES];
};

static void record_event(const char *format, ...) {
  char line[TEXT_BYTES];
  va_list arguments;
  va_start(arguments, format);
  int length = vsnprintf(line, sizeof(line) - 1, format, arguments);
  va_end(arguments);
  line[length] = '\n';
  int journal = open(getenv("EVENT_JOURNAL"), O_WRONLY | O_APPEND | O_CREAT, 0600);
  if (write(journal, line, (size_t)length + 1) < 0) {
    abort();
  }
  close(journal);
}

static int event_presence(const char *event) {
  static _Thread_local char journal_text[JOURNAL_BYTES];
  FILE *journal = fopen(getenv("EVENT_JOURNAL"), "r");
  if (journal == NULL) {
    return 0;
  }
  size_t length = fread(journal_text, 1, sizeof(journal_text) - 1, journal);
  journal_text[length] = '\0';
  fclose(journal);
  return strstr(journal_text, event) != NULL;
}

static struct step next_step(const char *path) {
  struct step step = {.condition = "never", .outcome = "secret"};
  char text[JOURNAL_BYTES / 16];
  FILE *source = fopen(path, "r");
  if (source == NULL) {
    return step;
  }
  size_t length = fread(text, 1, sizeof(text) - 1, source);
  text[length] = '\0';
  fclose(source);
  sscanf(text, "%255[^:]:%255[^\n]", step.condition, step.outcome);
  char *remainder = strchr(text, '\n');
  FILE *target = fopen(path, "w");
  if (target != NULL) {
    fputs(remainder == NULL ? "" : remainder + 1, target);
    fclose(target);
  }
  return step;
}

static int step_arrival(const struct step *step) {
  if (strcmp(step->condition, "now") == 0) {
    return 1;
  }
  if (strcmp(step->condition, "never") == 0) {
    return 0;
  }
  return event_presence(step->condition);
}
