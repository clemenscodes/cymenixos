int puts(const char *text);

int main(void) {
  puts("probe: foreign program running through /lib64/ld-linux-x86-64.so.2");
  return 0;
}
