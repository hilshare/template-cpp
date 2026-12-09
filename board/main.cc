// Your first check: fibonacci(10), timed on five boards. It's slow on purpose, so make it fast
// (step 3 of "Start" in README.md), then swap in your own checks. README.md shows how to add a
// library.

#include "hilshare/run.h"

namespace {

constexpr uint32_t fibonacci_input = 10;
constexpr uint32_t fibonacci_expected = 55;

// Tree recursion, slow on purpose: 2·F(index + 1) − 1 calls, so 177 for 10.
uint32_t fibonacci(uint32_t index) {
  if (index < 2) {
    return index;
  }
  return fibonacci(index - 1) + fibonacci(index - 2);
}

}  // namespace

int main() {
  Run run{};
  if (!start_run(run)) {
    return 0;
  }
  check(run, "fibonacci", fibonacci_expected, [] {
    uint32_t index = fibonacci_input;
    keep(index);
    return fibonacci(index);
  });
  finish_run(run);
  return 0;
}
