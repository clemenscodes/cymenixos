#include <dlfcn.h>
#include <p11-kit/pkcs11.h>
#include <stdlib.h>
#include <string.h>

#include "simulated_step.h"

static void *module;
static CK_FUNCTION_LIST_PTR library;
static CK_FUNCTION_LIST functions;
static char token_directory[PATH_BYTES];
static char token_name[TEXT_BYTES] = "here";

static void token_file(char *path, const char *name) {
  snprintf(path, PATH_BYTES * 2, "%s/%s", token_directory, name);
}

static CK_RV list_slots(CK_BBOOL token_presence, CK_SLOT_ID_PTR slots,
                        CK_ULONG_PTR count) {
  char absence[PATH_BYTES * 2];
  token_file(absence, "absence");
  if (access(absence, F_OK) == 0) {
    record_event("absent %s", token_name);
    *count = 0;
    return CKR_OK;
  }
  CK_SLOT_ID library_slots[16];
  CK_ULONG library_count = 16;
  CK_RV outcome =
      library->C_GetSlotList(token_presence, library_slots, &library_count);
  if (outcome != CKR_OK) {
    return outcome;
  }
  CK_ULONG position = 0;
  for (CK_ULONG index = 0; index < library_count; index++) {
    CK_TOKEN_INFO information;
    library->C_GetTokenInfo(library_slots[index], &information);
    if ((information.flags & CKF_TOKEN_INITIALIZED) == 0) {
      continue;
    }
    if (slots != NULL) {
      slots[position] = library_slots[index];
    }
    position++;
  }
  *count = position;
  return CKR_OK;
}

static CK_RV derive_key(CK_SESSION_HANDLE session, CK_MECHANISM_PTR mechanism,
                        CK_OBJECT_HANDLE key, CK_ATTRIBUTE_PTR attributes,
                        CK_ULONG attribute_count, CK_OBJECT_HANDLE_PTR secret) {
  (void)attributes;
  (void)attribute_count;
  char script[PATH_BYTES * 2];
  token_file(script, "script");
  record_event("asked %s", token_name);
  struct step step = next_step(script);
  while (!step_arrival(&step)) {
    usleep(POLL_MICROSECONDS);
  }
  if (strcmp(step.outcome, "secret") != 0) {
    record_event("untouched %s", token_name);
    return CKR_FUNCTION_FAILED;
  }
  CK_OBJECT_CLASS object_class = CKO_SECRET_KEY;
  CK_KEY_TYPE key_type = CKK_GENERIC_SECRET;
  CK_ULONG secret_bytes = 32;
  CK_BBOOL truth = CK_TRUE;
  CK_BBOOL falsehood = CK_FALSE;
  CK_ATTRIBUTE template[] = {
      {CKA_CLASS, &object_class, sizeof(object_class)},
      {CKA_KEY_TYPE, &key_type, sizeof(key_type)},
      {CKA_VALUE_LEN, &secret_bytes, sizeof(secret_bytes)},
      {CKA_SENSITIVE, &falsehood, sizeof(falsehood)},
      {CKA_EXTRACTABLE, &truth, sizeof(truth)},
      {CKA_TOKEN, &falsehood, sizeof(falsehood)},
  };
  CK_RV outcome = library->C_DeriveKey(session, mechanism, key, template,
                                       sizeof(template) / sizeof(template[0]),
                                       secret);
  record_event("answered %s", token_name);
  return outcome;
}

static void read_token_name(void) {
  const char *server = getenv("P11_KIT_SERVER_ADDRESS");
  if (server == NULL) {
    return;
  }
  const char *end = strrchr(server, '/');
  const char *start = end - 1;
  while (*start != '/') {
    start--;
  }
  snprintf(token_name, sizeof(token_name), "%.*s", (int)(end - start - 1),
           start + 1);
}

__attribute__((destructor)) static void close_module(void) {
  if (module != NULL) {
    dlclose(module);
  }
}

CK_RV C_GetFunctionList(CK_FUNCTION_LIST_PTR_PTR list) {
  if (library == NULL) {
    read_token_name();
    snprintf(token_directory, sizeof(token_directory), "%s/%s",
             getenv("TOKEN_DIRECTORY"), token_name);
    char configuration[PATH_BYTES * 2];
    token_file(configuration, "softhsm.conf");
    setenv("SOFTHSM2_CONF", configuration, 1);
    module = dlopen(TOKEN_LIBRARY, RTLD_NOW | RTLD_LOCAL);
    if (module == NULL) {
      return CKR_GENERAL_ERROR;
    }
    CK_C_GetFunctionList entry =
        (CK_C_GetFunctionList)dlsym(module, "C_GetFunctionList");
    CK_RV outcome = entry(&library);
    if (outcome != CKR_OK) {
      return outcome;
    }
    functions = *library;
    functions.C_GetFunctionList = C_GetFunctionList;
    functions.C_GetSlotList = list_slots;
    functions.C_DeriveKey = derive_key;
  }
  *list = &functions;
  return CKR_OK;
}
