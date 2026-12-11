# HILShare template for C and C++

[![Tested on HILShare](https://img.shields.io/badge/tested_on-HILShare-2457c5)](https://hilshare.dev)
[![Board](https://github.com/hilshare/template-cpp/actions/workflows/board.yml/badge.svg)](https://github.com/hilshare/template-cpp/actions/workflows/board.yml)

Push your C or C++ code, and it runs on five real dev boards on my desk: a Nucleo-F411RE, a
Raspberry Pi Pico 2, a XIAO ESP32-C3, an nRF52840-DK and a Nucleo-H753ZI. The result shows up as a
check on your commit, in about 2 to 3 minutes when the queue is empty. It's free.

You don't need to install anything: GitHub Actions builds your code, and my Pi runs it. No board,
no toolchain, no token and no secret. Your GitHub account must be at least 30 days old. For a
repository owned by an organization, it's the organization's age that counts right now.

## Start

1. Click **Use this template** on GitHub. The first push runs `fibonacci(10)` on all five boards.
2. Open the run in the **Actions** tab. Its summary has a table with the time of each check on
   each board.
3. Now the challenge: `fibonacci` in `board/main.cc` is slow on purpose, because it calls itself
   twice for every number. Rewrite it as a loop (you can edit it right on GitHub), push, and watch
   the time drop on every board.
4. Then put your own checks in its place.
5. In the second badge line at the top of this file, change `hilshare/template-cpp` to your
   repository. Add your own copyright line for your own code; `LICENSE` stays with this code.

`.github/dependabot.yml` opens a pull request once a month when an action in the workflow has a new
version. Delete it if you don't want that.

## Add it to a repository you already have

1. Copy `board/` and `.github/workflows/board.yml` into your repository.
2. Add your sources and your include path to `board/Makefile`, above the `include` line. Paths can
   start with `..`. `C_SRCS` holds C files, and `CXX_SRCS` holds C++ files:

   ```make
   C_SRCS := $(shell find ../src -name '*.c')
   CXX_SRCS := main.cc ../src/parser.cc
   override CPPFLAGS += -I../include
   ```

3. Add your checks to `board/main.cc`.
4. If your repository uses git submodules, add `submodules: recursive` to `actions/checkout` in
   `board.yml`.
5. If your main branch isn't `main`, change `branches: [main]` in `board.yml`.

The template doesn't run CMake. List your sources in `board/Makefile`, and copy the defines of your
CMake project to `CPPFLAGS`.

Your library can be plain C or C++, but `board/main.cc` and `hilshare/run.h` are C++20, so keep
`main.cc` a C++ file.

## Write your checks

Your test suite doesn't run on the board, so each test becomes a check:

```cpp
check(run, "parse", 123, [] { return parse("123"); });
```

Each check runs once to warm up the caches, then 5 more times on the clock, and every run has
to return the expected value. The time you see is the mean of the 5.

| Call | Passes if |
|---|---|
| `check(run, name, expected, task)` | Every run returns `expected` |
| `check_close(run, name, expected, tolerance, task)` | Every run is within `tolerance`, for `float` or `double` |
| `check_with_setup(run, name, expected, setup, task)` | Like `check`, but `setup()` makes a fresh input before each run, off the clock. Use it when your task changes its input in place |
| `check_close_with_setup(run, name, expected, tolerance, setup, task)` | Like `check_close`, but `setup()` makes a fresh input before each run, off the clock |

Each one takes an optional last argument: `{.samples = 10}` times 10 runs, `{.warm_up = 0}` shows
the cold time, and `{.budget = ...}` fails the check when it gets slow (see [Budgets](#budgets)).

- A result can be a number, a `bool` or a `Hexadecimal`. `Hexadecimal{value}` prints a `uint32_t`
  as eight hex digits. For your own type, write a `format_answer` next to it. To test more than
  one value, return a `bool`:

  ```cpp
  check(run, "parse", true, [] { return parse("1") == 1 && parse("2") == 2; });
  ```

- To test many values in one line, return a count of the failures.
- `keep(value)` stops the optimizer from working out the answer at build time. Pass your inputs
  through it, as the `fibonacci` example does.
- To find an expected value, run the check with any value, then read `answer` in the log.
- A space or `=` in a name or a result prints as `_`.
- `HILSHARE_BOARD_NUCLEO_F411RE`, `HILSHARE_BOARD_RASPBERRY_PI_PICO_2`, `HILSHARE_BOARD_XIAO_ESP32C3`,
  `HILSHARE_BOARD_NRF52840_DK` and `HILSHARE_BOARD_NUCLEO_H753ZI` are defined for their own board, for
  code that differs between the boards.
- To print your own debug lines, use `printf`. A line of your own must not start with `HILSHARE_`.

The check code lives in [hilshare/run](https://github.com/hilshare/run), which has the full
reference. `fetch-dependencies.sh` gets it.

### An example with a library

To test the SHA-256 of Mbed TLS:

1. Add a line to the end of `board/fetch-dependencies.sh`, with a pinned commit:

   ```sh
   # Mbed TLS v3.6.7.
   fetch mbedtls https://github.com/Mbed-TLS/mbedtls 068ff080b369adfac81509f9b57b2afabaf82dc5
   ```

2. Add these lines to `board/Makefile`, above the `include` line:

   ```make
   C_SRCS := third-party/mbedtls/library/sha256.c third-party/mbedtls/library/platform_util.c
   override CPPFLAGS += -I. -Ithird-party/mbedtls/include \
       -DMBEDTLS_CONFIG_FILE='"my_mbedtls_config.h"'
   ```

3. Write `board/my_mbedtls_config.h`. Don't call it `mbedtls_config.h`, because Mbed TLS finds its
   own file of that name first.

   ```c
   #define MBEDTLS_SHA256_C
   ```

4. Include the header in `board/main.cc`. It has its own `extern "C"`.

   ```cpp
   #include <mbedtls/sha256.h>
   ```

5. Add a check to `main`, before `finish_run(run)`. The expected value is the first four bytes of
   the SHA-256 of `abc`:

   ```cpp
   check(run, "sha256_abc", Hexadecimal{0xBA7816BF}, [] {
     const unsigned char input[] = {'a', 'b', 'c'};
     keep(input);
     unsigned char digest[32];
     mbedtls_sha256(input, sizeof(input), digest, 0);
     keep(digest);
     return Hexadecimal{(uint32_t{digest[0]} << 24) | (uint32_t{digest[1]} << 16) | (uint32_t{digest[2]} << 8) | uint32_t{digest[3]}};
   });
   ```

[hilshare/examples](https://github.com/hilshare/examples) has three apps made from this template:
sensor fusion with x-io Fusion, a Kalman filter with TinyEKF, and plain algorithms with no library.

## What a run can test

Your code runs as an app on [Tock](https://github.com/tock/tock), an embedded operating system
written in Rust. Tock keeps each app in its own memory with the memory protection hardware of the
chip. If your app crashes, only your app stops, and the board stays up for the next person.

HILShare is for code that computes: algorithms, parsers, crypto, math. Your app gets a console, a
cycle counter, the clock rate and an alarm. It can't touch a peripheral, an interrupt or a core
register (that faults), so drivers, an RTOS or a HAL won't run here.

| Limit | Nucleo-F411RE | Raspberry Pi Pico 2 | XIAO ESP32-C3 | nRF52840-DK | Nucleo-H753ZI |
|---|---|---|---|---|---|
| Core | Cortex-M4F at 100 MHz | Cortex-M33 at 150 MHz | RV32IMC at 160 MHz | Cortex-M4F at 64 MHz | Cortex-M7 at 400 MHz |
| Flash | 255 KB | 511 KB | 511 KB | 255 KB | 511 KB |
| RAM for the stack, the heap and the static data | 60 KB | 484 KB | 248 KB | 124 KB | 60 KB |
| Time | 15 s | 15 s | 15 s | 15 s | 15 s |

- An app that runs on all five boards must fit the smallest: 60 KB of RAM.
- The stack is 16 KB and the heap 8 KB. Change them with `STACK_SIZE` and `APP_HEAP_SIZE` in
  `board/Makefile`.
- Your test data goes in flash, in a `const` array. A run has no input.
- On the four Arm boards, `board/Makefile` adds `-mfloat-abi=softfp`, with `-mfpu=fpv4-sp-d16` on
  the F411 and the nRF52840-DK, `-mcpu=cortex-m33 -mfpu=fpv5-sp-d16` on the Pico 2 and
  `-mfpu=fpv5-d16` on the Nucleo-H753ZI. It also links the FPU builds of newlib that come with
  libtock-c. So your `float` math and library calls like `sinf` run on the FPU, and your `double`
  math does too on the Nucleo-H753ZI. The XIAO has no FPU, so its float math runs in software.
- `board/Makefile` turns off `_FORTIFY_SOURCE`, which libtock-c turns on, so a small `memcpy` in
  your timed code is a plain copy, not a checked call.
- `board/Makefile` builds your code with `-O3` and `-fno-math-errno`, so `sqrtf()` is one FPU
  instruction on the Arm boards. Your code can't read `errno` after a math call.
- `size_t` is 32 bits on these cores.
- `<vector>` and `<string>` cost about 36 KB of flash. `<iostream>` costs about 210 KB, so use
  `printf`.

One thing that surprises people: the Pico 2 and the XIAO run code from external flash through a
cache, so the first run of a short function is a lot slower. That's why each check warms up
first. `{.warm_up = 0}` shows you the cold time.

## When a run fails

Each board gets its own result, and the run summary has a section for each board.

| Exit | Meaning | What to do |
|---|---|---|
| 1 | A check failed | Read the check lines |
| 2 | The app doesn't fit the board | The error message tells you the fix |
| 5 | The app didn't start | The error message gives the reason. With no reason, look for a crash in code that runs before `main`, like a global constructor |
| 6 | The run didn't end | A failed `assert` prints its file and line. After a hang, the last `running` line names the check |
| 7 | HILShare can't read a line | Read the last lines of the log. A line of your own that starts with `HILSHARE_` is one cause |
| 8 | Three tries gave no result | The app printed no `HILSHARE_START_EXECUTION` and didn't exit. Look for a hang before the first check |
| 9 | The app crashed | The **where it crashed** job of the run gives the function and the source line |

An `assert` ends the run, so the checks after it don't run. The check lines before it stay in the
log.

After a crash on a Cortex-M board, a fault line with no `pc` is usually a stack overflow: the
address is just below the app RAM (for example `0x20003f48`). Make `STACK_SIZE` bigger, or use less
stack.

## Budgets

A budget makes a check fail when it gets slower than a limit you set, in microseconds:

```cpp
check(run, "parse", 123, [] { return parse("123"); }, {.budget = {.nucleo_f411re = 40, .xiao_esp32c3 = 35}});
```

A board that the budget leaves out has no limit. A good start is 1.1 × the time that the run
summary shows. These are real boards, so the times move a little between runs. Measure again after
you change the compiler, the libtock-c commit, the hilshare/run commit or the flags in
`board/Makefile`. A kernel update can move a time too; the
[action release notes](https://github.com/hilshare/action/releases) list each one.

## Build on your own machine

You don't need this to use HILShare, but it's handy for fast build checks.

1. Install the toolchains, `unzip` and elf2tab 0.13.0. elf2tab is a Rust tool, so you need cargo
   from [rustup](https://rustup.rs) for it. On Ubuntu 24.04:

   ```sh
   sudo apt-get install --no-install-recommends gcc-arm-none-eabi gcc-riscv64-unknown-elf unzip
   cargo install elf2tab --version 0.13.0 --locked
   ```

2. From `board/`, run `./fetch-dependencies.sh`, then `./build-tab.sh`. The app file is
   `board/build/my-app.tab`.

The first build downloads newlib and libc++ for libtock-c, about 600 MB. libtock-c picks them by the
major version of your GCC, so use GCC 13, as on Ubuntu 24.04 and in the workflow. Another version
can fail to link, or give other times. I build on Ubuntu; macOS should work with GCC 13, but I
haven't tried it.

`build-tab.sh` builds the app once for each board, at the addresses of that board, and packs the
builds into one TAB file.

To run on fewer boards, remove them from `HILSHARE_BOARDS` in `board/Makefile`. To rename the app,
change `PACKAGE_NAME` in `board/Makefile`; the workflow reads it from there. Keep the name under
about 50 bytes, because elf2tab panics on a longer one.

| Text in the build log | Fix |
|---|---|
| `no board define: build with ./build-tab.sh` | Build with `./build-tab.sh` |
| `write a format_answer for this answer type` | The result type of a check has no printer. Return a number, a `bool` or a `Hexadecimal`, or add an overload |
| `undefined reference` to a C function, from `main.cc` | Put the C header inside `extern "C" { }` |
| `undefined reference to _gettimeofday` | The boards have no wall clock, so `time()` and `std::chrono` don't link. Give the library a fixed time |
| `undefined reference to __tls_get_addr` | The app has one thread. Add `-Dthread_local=` to `CPPFLAGS` |
| `undefined reference to __atomic_fetch_add_8` | These cores have no 64-bit atomics. The app has one thread, so a plain `uint64_t` is safe |
| `multiple definition of yield` | libtock-c defines `yield`, `command`, `subscribe`, `allow` and `memop`. Add `-Dyield=library_yield` to `CPPFLAGS` |
| `exception handling disabled` | The template builds with `-fno-exceptions`. The library must build without exceptions |
| `cannot use 'typeid' with '-fno-rtti'` | The template builds with `-fno-rtti`. The library must build without RTTI |
| `thread` is not a member of `std` | The app has one thread, so `std::thread` doesn't exist here |
| A warning like `-Wfloat-equal` in a library's code | libtock-c turns on extra warnings. They don't stop the build, but to hide one, add `override CPPFLAGS += -Wno-float-equal` below the `include` line of `board/Makefile` |

Some code builds fine and crashes on the board:

| Code | Why, and the fix |
|---|---|
| A prebuilt `.a` file | A Cortex-M app reads its data through `r9`. Build the library from source, or with `-fPIC -msingle-pic-base -mpic-register=r9 -mno-pic-data-is-text-relative`. The XIAO needs a library built for `rv32imc` |
| Assembly | On a Cortex-M, your assembly must keep `r9`, and it must not use an absolute address |
| `fopen` | The boards have no file system. Put your data in flash |

## Your daily runs

Each account has 60 runs a day, for all its repositories. Each board of a push is one run, so a
push uses five. A new push to a pull request replaces its queued job, but a cancelled job still
counts. To skip the boards for a commit, add `[skip ci]` to its message. A push to `main` that only
changes Markdown files or `LICENSE` doesn't run the boards. The run summary shows how many runs you
have left.

## The fine print

- A run has 15 s from boot to exit, and a sleep counts.
- Don't time a section that sleeps with `cycles`: the CPU sleeps in `WFI`, and on the Nucleo-F411RE
  the cycle counter can stop there. Use the alarm ticks instead (driver `0x0`; command 1 gives the
  tick rate).
- Your app runs with no timeslice, so nothing takes the CPU from it on a timer. A timed section
  only sees an interrupt that your app asked for, like the alarm or a console write, and
  `timeslices` on the exit line stays 0.
- A pull request from a fork or from Dependabot gets no sign-in token from GitHub, so the boards
  don't run for it, and its check stays green. The boards run after the merge.
- The HILShare step sits in a job of its own with just `contents: read` and `id-token: write`, so
  the sign-in token never meets your other secrets. Keep it that way if you add steps. If you'd
  rather pick when you get action updates, pin `hilshare/action` to a full commit SHA.
- The app prints the lines of the [HILShare contract](https://github.com/hilshare/action/blob/main/SPECS.md),
  and it decides `PASS` or `FAIL`. The [action](https://github.com/hilshare/action) has the exit
  codes and the limits, and each run accepts the
  [terms](https://github.com/hilshare/action/blob/main/TERMS.md).
- To find the source line of a crash by hand, download the `my-app-elf` artifact of the run, unzip
  it, and run `board/addr2line.sh` with the board, the `pc` and the folder:
  `./addr2line.sh nucleo-f411re 0x08040a3c ~/Downloads/my-app-elf`. After a local build, leave out
  the folder.
- `./fetch-dependencies.sh` gets libtock-c at a pinned commit and applies
  `libtock-c-init-array.patch`, the crt0 of [tock/libtock-c#606](https://github.com/tock/libtock-c/pull/606).
  With it, crt0 calls your global constructors before `main` and the `.fini_array` functions at
  `exit`, and a NULL pointer stays NULL after relocation.
- `Makefile` sets `KERNEL_MINOR_VERSION := 3`, the version that the Tock 2.3 kernel reports. Each
  board builds in its own folder, `board/build/<board>/`, and gets its own TBF in the TAB:

  | Board | TBF name |
  |---|---|
  | `nucleo-f411re` | `cortex-m4.0x08040080.0x20008000` |
  | `raspberry-pi-pico-2` | `cortex-m4.0x10040080.0x20008000` |
  | `xiao-esp32c3` | `rv32imc.0x42100080.0x3FCA0000` (code and RAM at fixed addresses) |
  | `nrf52840-dk` | `cortex-m4.0x00040080.0x20010000` |
  | `nucleo-h753zi` | `cortex-m7` |

This is the log of a run on a Nucleo-F411RE. The kernel prints the lines that start with `␞` (the
byte `0x1E`), and your app prints the rest:

```
␞HILSHARE_KERNEL_BOOT version=0.7.0 clock_hz=100000000
␞HILSHARE_KERNEL_APP_START name=my-app
HILSHARE_START_EXECUTION
HILSHARE_FIRMWARE=0.1.0
running fibonacci
HILSHARE_CHECK name=fibonacci status=PASS answer=55 cycles=1714 min_cycles=1694 max_cycles=1789 us=17.14 overhead_us=1.61 samples=5 stack_bytes=492
HILSHARE_CHECKS_PASSED=1/1
HILSHARE_RESULT=PASS
␞HILSHARE_KERNEL_APP_EXIT name=my-app code=0 flash=32768 ram=32768 stack=592 heap=0 grants=1196 syscalls=33 timeslices=0
```

## Show your results

All green? Send it to [Show and tell](https://github.com/hilshare/show-and-tell), where I pick five
favorites each month, and you can add the badge to your README. Did HILShare help a paper, a class
or a blog post? [Cite it](https://github.com/hilshare/action#cite-hilshare).

## Licence

Apache License 2.0, in [LICENSE](LICENSE).
