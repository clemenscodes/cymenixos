#include <dlfcn.h>
#include <errno.h>
#include <p11-kit/pkcs11.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum { PATH_BYTES = 512, LINE_BYTES = 128, SLOT_LIMIT = 16, SERIAL_DIGITS = 8 };
enum { TOUCH_SECONDS = 9, POLL_MICROSECONDS = 20000 };

static CK_FUNCTION_LIST_PTR library;
static CK_FUNCTION_LIST functions;
static char machine_name[LINE_BYTES] = "local";
static char session_serial[SERIAL_DIGITS + 1];
static int program_end;

static void state_program_end(void) { program_end = 1; }

static void race_path(char *path, const char *directory) {
  snprintf(path, PATH_BYTES, "%s/%s/%s", getenv("RACE_DIRECTORY"), directory,
           machine_name);
}

static void record(const char *event, const char *detail) {
  char path[PATH_BYTES];
  snprintf(path, sizeof(path), "%s/journal", getenv("RACE_DIRECTORY"));
  FILE *journal = fopen(path, "a");
  fprintf(journal, "%s %s %s\n", event, machine_name, detail);
  fclose(journal);
}

static CK_RV read_token(CK_SLOT_ID slot, CK_TOKEN_INFO_PTR information) {
  CK_RV outcome = library->C_GetTokenInfo(slot, information);
  if (outcome != CKR_OK) {
    return outcome;
  }
  const char *mark = memchr(information->label, '#', sizeof(information->label));
  if (mark != NULL) {
    memset(information->serialNumber, ' ', sizeof(information->serialNumber));
    memcpy(information->serialNumber, mark + 1, SERIAL_DIGITS);
  }
  return CKR_OK;
}

static int plugged_presence(CK_SLOT_ID slot) {
  CK_TOKEN_INFO information;
  char path[PATH_BYTES];
  char line[LINE_BYTES];
  int presence = 0;
  if (read_token(slot, &information) != CKR_OK) {
    return 0;
  }
  race_path(path, "cards");
  FILE *cards = fopen(path, "r");
  while (cards != NULL && fgets(line, sizeof(line), cards) != NULL) {
    if (memcmp(line, information.serialNumber, SERIAL_DIGITS) == 0) {
      presence = 1;
    }
  }
  if (cards != NULL) {
    fclose(cards);
  }
  return presence;
}

static void occupy_card(void) {
  char program_path[PATH_BYTES];
  char agent_path[PATH_BYTES];
  char program_name[LINE_BYTES] = "";
  race_path(program_path, "agent_starts");
  FILE *program = fopen(program_path, "r");
  if (program == NULL) {
    return;
  }
  if (fscanf(program, "%127s", program_name) == 1 &&
      strcmp(program_name, program_invocation_short_name) == 0) {
    race_path(agent_path, "occupied");
    rename(program_path, agent_path);
    record("occupation", program_name);
  }
  fclose(program);
}

static CK_RV list_slots(CK_BBOOL token_presence, CK_SLOT_ID_PTR slots,
                        CK_ULONG_PTR count) {
  CK_SLOT_ID library_slots[SLOT_LIMIT];
  CK_ULONG library_count = SLOT_LIMIT;
  char path[PATH_BYTES];
  race_path(path, "cards");
  if (access(path, F_OK) != 0) {
    return CKR_DEVICE_ERROR;
  }
  CK_RV outcome =
      library->C_GetSlotList(token_presence, library_slots, &library_count);
  if (outcome != CKR_OK) {
    return outcome;
  }
  occupy_card();
  race_path(path, "occupied");
  if (access(path, F_OK) == 0) {
    *count = 0;
    return CKR_OK;
  }
  CK_ULONG position = 0;
  for (CK_ULONG index = 0; index < library_count; index++) {
    if (plugged_presence(library_slots[index])) {
      if (slots != NULL) {
        slots[position] = library_slots[index];
      }
      position++;
    }
  }
  *count = position;
  return CKR_OK;
}

static CK_RV login(CK_SESSION_HANDLE session, CK_USER_TYPE user,
                   CK_UTF8CHAR_PTR pin, CK_ULONG length) {
  CK_SESSION_INFO state;
  CK_TOKEN_INFO information;
  library->C_GetSessionInfo(session, &state);
  read_token(state.slotID, &information);
  memcpy(session_serial, information.serialNumber, SERIAL_DIGITS);
  CK_RV outcome = library->C_Login(session, user, pin, length);
  record(outcome == CKR_OK ? "login" : "refusal", session_serial);
  return outcome;
}

static CK_RV await_touch(void) {
  char path[PATH_BYTES];
  char line[LINE_BYTES] = "";
  record("blink", session_serial);
  race_path(path, "touches");
  FILE *touches;
  while ((touches = fopen(path, "r")) == NULL) {
    usleep(POLL_MICROSECONDS);
  }
  if (fgets(line, sizeof(line), touches) == NULL) {
    line[0] = '\0';
  }
  fclose(touches);
  unlink(path);
  if (strncmp(line, "missed", 6) == 0) {
    sleep(TOUCH_SECONDS);
    record("untouched", session_serial);
    return CKR_FUNCTION_FAILED;
  }
  return CKR_OK;
}

static CK_RV close_session(CK_SESSION_HANDLE session) {
  return program_end ? CKR_OK : library->C_CloseSession(session);
}

static CK_RV finalize_library(void *reserved) {
  return program_end ? CKR_OK : library->C_Finalize(reserved);
}

static CK_RV sign(CK_SESSION_HANDLE session, CK_BYTE_PTR data,
                  CK_ULONG data_length, CK_BYTE_PTR signature,
                  CK_ULONG_PTR signature_length) {
  CK_RV outcome = signature == NULL ? CKR_OK : await_touch();
  if (outcome != CKR_OK) {
    return outcome;
  }
  return library->C_Sign(session, data, data_length, signature,
                         signature_length);
}

static CK_RV finish_signature(CK_SESSION_HANDLE session, CK_BYTE_PTR signature,
                              CK_ULONG_PTR signature_length) {
  CK_RV outcome = signature == NULL ? CKR_OK : await_touch();
  if (outcome != CKR_OK) {
    return outcome;
  }
  return library->C_SignFinal(session, signature, signature_length);
}

CK_RV C_GetFunctionList(CK_FUNCTION_LIST_PTR_PTR list) {
  if (library == NULL) {
    const char *server = getenv("P11_KIT_SERVER_ADDRESS");
    if (server != NULL) {
      const char *start = strstr(server, "p11-kit-remote/");
      sscanf(start, "p11-kit-remote/%127[^/]", machine_name);
    }
    void *module = dlopen(TOKEN_LIBRARY, RTLD_NOW | RTLD_LOCAL);
    CK_C_GetFunctionList entry =
        (CK_C_GetFunctionList)dlsym(module, "C_GetFunctionList");
    CK_RV outcome = entry(&library);
    if (outcome != CKR_OK) {
      return outcome;
    }
    atexit(state_program_end);
    functions = *library;
    functions.C_GetFunctionList = C_GetFunctionList;
    functions.C_GetSlotList = list_slots;
    functions.C_GetTokenInfo = read_token;
    functions.C_Login = login;
    functions.C_CloseSession = close_session;
    functions.C_Finalize = finalize_library;
    functions.C_Sign = sign;
    functions.C_SignFinal = finish_signature;
  }
  *list = &functions;
  return CKR_OK;
}
