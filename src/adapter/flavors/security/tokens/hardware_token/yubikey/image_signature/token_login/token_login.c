#include <dlfcn.h>
#include <p11-kit/pkcs11.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

enum { LOGIN_OK = 0, LOGIN_FAILURE = 1, WRONG_PIN = 3, LOCKED_PIN = 4, HIDDEN_CARD = 6 };
enum { PIN_DESCRIPTOR = 3, SLOT_LIMIT = 32, PIN_BYTES = 256 };

static int find_token(CK_FUNCTION_LIST_PTR library, const char *serial,
                      CK_SLOT_ID *token_slot, CK_TOKEN_INFO *information) {
  CK_SLOT_ID slots[SLOT_LIMIT];
  CK_ULONG count = SLOT_LIMIT;
  if (library->C_GetSlotList(CK_TRUE, slots, &count) != CKR_OK) {
    return 0;
  }
  size_t length = strlen(serial);
  for (CK_ULONG index = 0; index < count; index++) {
    if (library->C_GetTokenInfo(slots[index], information) == CKR_OK &&
        length <= sizeof(information->serialNumber) &&
        memcmp(information->serialNumber, serial, length) == 0 &&
        (length == sizeof(information->serialNumber) ||
         information->serialNumber[length] == ' ')) {
      *token_slot = slots[index];
      return 1;
    }
  }
  return 0;
}

static CK_ULONG read_pin(CK_UTF8CHAR *pin) {
  CK_ULONG length = 0;
  ssize_t count;
  while (length < PIN_BYTES &&
         (count = read(PIN_DESCRIPTOR, pin + length, PIN_BYTES - length)) > 0) {
    length += (CK_ULONG)count;
  }
  if (length > 0 && pin[length - 1] == '\n') {
    length--;
  }
  return length;
}

static int login(CK_FUNCTION_LIST_PTR library, const char *serial) {
  CK_SLOT_ID token_slot;
  CK_TOKEN_INFO information;
  CK_SESSION_HANDLE session;
  if (!find_token(library, serial, &token_slot, &information)) {
    fprintf(stderr, "error: token-login: no card %s\n", serial);
    return HIDDEN_CARD;
  }
  if (library->C_OpenSession(token_slot, CKF_SERIAL_SESSION, NULL, NULL,
                             &session) != CKR_OK) {
    fprintf(stderr, "error: token-login: no session with %s\n", serial);
    return LOGIN_FAILURE;
  }
  CK_UTF8CHAR pin[PIN_BYTES];
  CK_ULONG length = read_pin(pin);
  CK_RV outcome = library->C_Login(session, CKU_USER, pin, length);
  explicit_bzero(pin, sizeof(pin));
  if (outcome == CKR_OK) {
    return LOGIN_OK;
  }
  if (outcome == CKR_PIN_LOCKED) {
    return LOCKED_PIN;
  }
  if (outcome != CKR_PIN_INCORRECT && outcome != CKR_PIN_LEN_RANGE &&
      outcome != CKR_PIN_INVALID) {
    fprintf(stderr, "error: token-login: C_Login 0x%lx\n", outcome);
    return LOGIN_FAILURE;
  }
  if (library->C_GetTokenInfo(token_slot, &information) == CKR_OK) {
    if ((information.flags & CKF_USER_PIN_LOCKED) != 0) {
      return LOCKED_PIN;
    }
    if ((information.flags & CKF_USER_PIN_FINAL_TRY) != 0) {
      puts("final");
    }
  }
  return WRONG_PIN;
}

int main(int count, char **arguments) {
  if (count != 3) {
    fputs("error: token-login: expected a module and a serial\n", stderr);
    return LOGIN_FAILURE;
  }
  void *module = dlopen(arguments[1], RTLD_NOW | RTLD_LOCAL);
  if (module == NULL) {
    fprintf(stderr, "error: token-login: %s\n", dlerror());
    return LOGIN_FAILURE;
  }
  CK_C_GetFunctionList entry =
      (CK_C_GetFunctionList)dlsym(module, "C_GetFunctionList");
  CK_FUNCTION_LIST_PTR library;
  if (entry == NULL || entry(&library) != CKR_OK ||
      library->C_Initialize(NULL) != CKR_OK) {
    fputs("error: token-login: the module does not start\n", stderr);
    return LOGIN_FAILURE;
  }
  int status = login(library, arguments[2]);
  library->C_Finalize(NULL);
  return status;
}
