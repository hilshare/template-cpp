// CRC-32 of a fixed text, timed on the board. Swap text, crc32 and the check for your own
// checks. README.md shows how to add a library.

#include "hilshare/run.h"

namespace {

const char text[] = "The quick brown fox jumps over the lazy dog";
constexpr uint32_t crc32_expected = 0x414FA339;

// The reflected CRC-32 of IEEE 802.3: polynomial 0xEDB88320, one bit at a time.
uint32_t crc32(const char* data, size_t length) {
  uint32_t remainder = 0xFFFFFFFF;
  for (size_t index = 0; index < length; index++) {
    remainder ^= static_cast<uint8_t>(data[index]);
    for (int bit = 0; bit < 8; bit++) {
      uint32_t mask = -(remainder & 1);
      remainder = (remainder >> 1) ^ (0xEDB88320 & mask);
    }
  }
  return ~remainder;
}

}  // namespace

int main() {
  Run run{};
  if (!start_run(run)) {
    return 0;
  }
  check(run, "crc32", Hexadecimal{crc32_expected}, [] {
    keep(text);
    return Hexadecimal{crc32(text, sizeof(text) - 1)};
  });
  // Want the check to fail when it gets slow? Give it a budget in microseconds. Boards you
  // leave out have no limit. `.samples = 10` or `.warm_up = 0` change how it's timed:
  //
  // check(run, "crc32", Hexadecimal{crc32_expected}, [] {
  //   keep(text);
  //   return Hexadecimal{crc32(text, sizeof(text) - 1)};
  // }, {.budget = {.nucleo_f411re = 31, .xiao_esp32c3 = 37}});
  finish_run(run);
  return 0;
}
