# HILShare template for C and C++

[![Tested on HILShare](https://img.shields.io/badge/tested_on-HILShare-2457c5)](https://hilshare.dev)
[![Board](https://github.com/hilshare/template-cpp/actions/workflows/board.yml/badge.svg)](https://github.com/hilshare/template-cpp/actions/workflows/board.yml)

Push your C or C++ code, and it runs on five real dev boards on my desk: a Nucleo-F411RE, a
Raspberry Pi Pico 2, a XIAO ESP32-C3, an nRF52840-DK and a Nucleo-H753ZI. The result shows up as a
check on your commit, in about 2 to 3 minutes when the queue is empty. You need no board, no token
and no secret, and it is free. Your GitHub account must be 30 days old or more.

## Use

For a new repository:

1. Select **Use this template** on GitHub. The first push starts a run on each board.
2. Replace `text`, `crc32` and the check in `board/main.cc` with your own checks.
3. Add your own copyright line for your own code. `LICENSE` stays with this code. In the two badge
   lines at the top of this file, change `hilshare/template-cpp` to your repository.

For a repository that you already have:

1. Copy `board/` and `.github/workflows/board.yml` into your repository.
2. Add your sources and your include path to `board/Makefile`, above the `include` line. A path can
   start with `..`. `C_SRCS` holds C files, and `CXX_SRCS` holds C++ files.

   ```make
   C_SRCS := $(shell find ../src -name '*.c')
   CXX_SRCS := main.cc ../src/parser.cc
   override CPPFLAGS += -I../include
   ```

3. Add your checks to `board/main.cc`.
4. If your repository uses git submodules, add `submodules: recursive` to `actions/checkout` in
   `board.yml`.

This template does not run CMake. List the sources in `board/Makefile`, and copy the defines of your
CMake project to `CPPFLAGS`.

The name `my-app` can stay. To change it, change `PACKAGE_NAME` in `board/Makefile`, and in
`board.yml` the `app` path and the artifact names `my-app-tab` (two places) and `my-app-elf`.
The name must be about 50 bytes or less, because elf2tab stops with a panic on a longer name.

To run on fewer boards, remove the board from `HILSHARE_BOARDS` in `board/Makefile`.
`board: all` in `board.yml` then runs each board that the TAB holds.

## A surprise

The Raspberry Pi Pico 2 and the XIAO ESP32-C3 run code from external flash through a cache. The
first run of a short function is slow, because the cache is cold. To time it warm, run it one time
before you time it.

## Build

`build-tab.sh` makes your app file, a TAB. A TAB holds one TBF for each board, and a TBF is your
app, built for the core and the addresses of one board.

Install `arm-none-eabi-gcc`, `riscv64-unknown-elf-gcc`, `unzip` and elf2tab 0.13.0. Then, from
`board/`:

```sh
./fetch-dependencies.sh
./build-tab.sh
```

Use GCC 13, as on Ubuntu 24.04. libtock-c selects its precompiled newlib and libc++ from the major
version of each compiler, so another version can give other figures.
`./fetch-dependencies.sh` gets libtock-c at a pinned commit into `third-party/`, and applies
`libtock-c-init-array.patch`: the crt0 of libtock-c `658273f8` and of
[tock/libtock-c#606](https://github.com/tock/libtock-c/pull/606). With it, a NULL pointer stays NULL
after the relocation, crt0 calls the global constructors before `main`, and it calls the
`.fini_array` functions at `exit`. The first build downloads newlib and libc++ for libtock-c, about
600 MB. The TAB is `board/build/my-app.tab`.

`build-tab.sh` runs `make` one time for each board of `HILSHARE_BOARDS`, with `HILSHARE_BOARD` set
to the board name and `-j` for a parallel build, then `make tab` puts the five TBFs in one TAB:

| Board | TBF name | Code |
|---|---|---|
| `nucleo-f411re` | `cortex-m4` | Position-independent |
| `raspberry-pi-pico-2` | `cortex-m4.0x10040080.0x20008000` | Position-independent |
| `xiao-esp32c3` | `rv32imc.0x42100080.0x3FCA0000` | Code at `0x42100080`, RAM at `0x3FCA0000` |
| `nrf52840-dk` | `cortex-m4.0x00040080.0x20010000` | Position-independent |
| `nucleo-h753zi` | `cortex-m7` | Position-independent, for the Cortex-M7 |

Each board has its own build directory, `board/build/<board>/`, because each build has its own board
define. `Makefile` sets `KERNEL_MINOR_VERSION := 3`, the version that the Tock release-2.3.0 kernel
reports. Before the run, HILShare checks the TAB against the board. A TAB with another value ends
at exit 2, and the error message tells you the fix.

## What a run can test

Your code runs as an app on [Tock](https://github.com/tock/tock), an embedded operating system
written in Rust. Tock keeps each app in its own memory with the memory protection hardware of the
chip. If your app crashes, only your app stops, and the board stays up for the next person.

HILShare is for code that computes: algorithms, parsers, crypto, math. The kernel gives an app a
console, a cycle counter, the clock rate and an alarm. The app runs unprivileged, in its own flash
and RAM. It cannot touch a peripheral, an interrupt or a register of the core, and such an access
faults. So drivers, an RTOS or a HAL do not run here.

| Limit | Nucleo-F411RE | Raspberry Pi Pico 2 | XIAO ESP32-C3 | nRF52840-DK | Nucleo-H753ZI |
|---|---|---|---|---|---|
| Core | Cortex-M4F at 100 MHz | Cortex-M33 at 150 MHz | RV32IMC at 160 MHz | Cortex-M4F at 64 MHz | Cortex-M7 at 400 MHz |
| Flash, with the TBF header | 256 KB | 512 KB | 512 KB | 256 KB | 512 KB |
| Most RAM for the stack, the heap and the static data, as `minimum_ram_size` | 64408 bytes | 498552 bytes | 256448 bytes | 129944 bytes | 64184 bytes |
| Stack | 16 KB, with `STACK_SIZE` in `board/Makefile` | The same | The same | The same | The same |
| Heap | 8 KB, with `APP_HEAP_SIZE` in `board/Makefile` | The same | The same | The same | The same |
| Time | 10 s, about 10⁹ cycles | 10 s, about 1.5 × 10⁹ cycles | 10 s, about 1.6 × 10⁹ cycles | 10 s, about 6.4 × 10⁸ cycles | 10 s, about 4 × 10⁹ cycles |

- Above the RAM limit of a board, the run on that board ends at exit 2, and the error message gives
  the limit. The Nucleo-H753ZI (64184 bytes) sets the RAM limit of an app that runs on the five
  boards.
- The console: on the Nucleo-F411RE, a check takes about 2.5 ms, so one run holds about 3900
  checks. Use this figure as a guide for the other boards.
- A sleep counts in the time.
- Your test data goes in flash, in a `const` array. A run has no input.

The C++ standard library has these costs in flash:

| Header | Flash |
|---|---|
| `<vector>`, `<string>` | About 36 KB |
| `<iostream>` | About 210 KB. Use `printf` |

libtock-c builds each Cortex-M app with `-mfloat-abi=soft`, so floating-point math runs in software on
each board. This is also true on the four Arm boards, where the FPU is on.
The RV32IMC core has no FPU. The results are correct, and the code takes more time than firmware that
uses an FPU. `size_t` has 32 bits, so a value that you copy from a 64-bit host can differ.

## Write your checks

The tests of your library do not run on the board. Copy each test into one check:

| Call | The check passes if |
|---|---|
| `check(run, name, expected, task)` | The result equals `expected` |
| `check_close(run, name, expected, tolerance, task)` | `\|result − expected\| ≤ tolerance`, for `double` |
| `check_within_budget(run, name, expected, budget, task)` | The result equals `expected`, and the time is not above the limit of `budget` for the board |

- `task` is a lambda that returns the result. It runs one time, and each call prints a line with the
  time and the stack.
- A `Budget` has one limit in microseconds for each board:

  ```cpp
  constexpr Budget parse_budget{
      .nucleo_f411re = 40, .raspberry_pi_pico_2 = 30, .xiao_esp32c3 = 35, .nrf52840_dk = 120, .nucleo_h753zi = 10};
  ```

- An answer can be a number, a `bool` or a `Hexadecimal`. A number prints in full decimal, and
  `Hexadecimal{value}` prints a `uint32_t` as eight hexadecimal digits. Another type needs an
  overload of `format_answer`.
- To test more than one value, return a `bool`:

  ```cpp
  check(run, "parse", true, [] { return parse("1") == 1 && parse("2") == 2; });
  ```

- To test many values in one line of the log, return a count of the failures.
- `keep` holds a value in the timed section, out of the reach of the optimizer.
- A space in a name or in a result prints as `_`. The check `"parse valid input"` prints as
  `parse_valid_input`.
- If an answer is incorrect, the line also holds `expected=`.
- To find an expected value, run the check with any value, then read `answer` from the log.
- The define `HILSHARE_BOARD_NUCLEO_F411RE`, `HILSHARE_BOARD_RASPBERRY_PI_PICO_2`,
  `HILSHARE_BOARD_XIAO_ESP32C3`, `HILSHARE_BOARD_NRF52840_DK` or `HILSHARE_BOARD_NUCLEO_H753ZI` names the board of the build, for code that differs between the
  boards.

To test the SHA-256 of Mbed TLS:

1. Add one line to the end of `board/fetch-dependencies.sh`, with a pinned commit:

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

3. Write `board/my_mbedtls_config.h`. The name must differ from `mbedtls_config.h`, because Mbed TLS
   finds its own file of that name first.

   ```c
   #define MBEDTLS_SHA256_C
   ```

4. Add this line to `board/main.cc`, below the other `#include` line. The header of Mbed TLS has its
   own `extern "C"`.

   ```cpp
   #include <mbedtls/sha256.h>
   ```

5. Add one check to `main`, before `finish_run(run)`. The expected value is the first four bytes of
   the SHA-256 of `abc`.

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

6. Push. The job log shows the check line of each board.

[hilshare/examples](https://github.com/hilshare/examples) has three apps made from this template, each
on the five boards: Mbed TLS, an FFT of KISS FFT, and three problems with fixed inputs.

## Build errors

| Text in the build log | Correction |
|---|---|
| `no board define: build with ./build-tab.sh` | Build with `./build-tab.sh` |
| `undefined reference` to a C function, from `main.cc` | Put the C header inside `extern "C" { }` |
| `undefined reference to _gettimeofday` | The boards have no wall clock. `time()` and `std::chrono` do not link. Time a section with `check`, and give the library a fixed time |
| `undefined reference to __tls_get_addr` | The app has one thread, so `thread_local` has no use. Add `-Dthread_local=` to `CPPFLAGS` |
| `undefined reference to __atomic_fetch_add_8` | These cores have no 64-bit atomics. The app has one thread, so a plain `uint64_t` is safe |
| `multiple definition of yield` | libtock-c defines `yield`, `command`, `subscribe`, `allow` and `memop`. Add `-Dyield=library_yield` to `CPPFLAGS` |
| `exception handling disabled` | The template uses `-fno-exceptions`. The library must build without exceptions |
| `cannot use 'typeid' with '-fno-rtti'` | The template uses `-fno-rtti`. The library must build without RTTI |
| `thread` is not a member of `std` | The app has one thread. `std::thread` does not exist here |

## Failures with no build error

| Failure | Reason and correction |
|---|---|
| A `.a` file from another build faults | A Cortex-M app reads its data through `r9`. Build the library from source, or with `-fPIC -msingle-pic-base -mpic-register=r9 -mno-pic-data-is-text-relative`. The XIAO build has fixed addresses, and it needs a library built for `rv32imc` |
| Assembly code faults | On a Cortex-M, your assembly must keep `r9`, and it must not use an absolute address |
| `fopen` fails | The boards have no file system. Put your data in flash |

## Read a failure

| Exit | Meaning | What to do |
|---|---|---|
| 1 | The app reported `FAIL` | Read the check lines |
| 2 | The TAB fails preflight | The error message tells you the fix |
| 5 | The kernel did not load the app, or the app did not start a run | The error message gives the reason of the kernel. With no reason, look for a fault in code that runs before `main` |
| 6 | The run did not end | A failed `assert` prints its file and its line. After a hang, the last `running` line names the check |
| 7 | A line that HILShare cannot read | Read the last lines of the log. A check line with an `=` in its name is one cause |
| 8 | Three attempts gave no verdict | The app printed no `HILSHARE_START_EXECUTION` and did not exit. Look for a hang before the first check |
| 9 | The app faulted | Read `reason`, `addr` and `pc` on the fault line |

Each board gives its own exit code, and the step summary has one section for each board. An `assert`
ends the run, so the later checks do not run. The check lines above it stay in the log.

To find the source line of a fault, download the artifact `my-app-elf` from the workflow run and
unzip it. Then run `board/addr2line.sh` with the board, the value of `pc` and the directory of the
artifact:

```sh
./addr2line.sh nucleo-f411re 0x08040a3c ~/Downloads/my-app-elf
```

After a local build, leave out the directory. On Ubuntu,
`sudo apt-get install binutils-arm-none-eabi binutils-riscv64-unknown-elf` installs the two
`addr2line` tools.

A stack overflow writes below the app RAM, so it gives exit 9:

| Board | `reason` | `addr` | `pc` |
|---|---|---|---|
| Nucleo-F411RE | `mpu_stacking` or `mpu_data` | Just below the start of the app RAM, for example `0x20003f48` | Absent, because the stack holds no exception frame |
| Raspberry Pi Pico 2 | `mpu_stacking` or `mpu_data` | Just below the start of the app RAM, for example `0x200041e8` | Absent, because the stack holds no exception frame |
| XIAO ESP32-C3 | `pmp_store` | Just below `0x3FCA0000`, for example `0x3fc9ff70` | Present |
| nRF52840-DK | `mpu_stacking` or `mpu_data` | Just below the start of the app RAM | Absent, because the stack holds no exception frame |
| Nucleo-H753ZI | `mpu_stacking` or `mpu_data` | Just below the start of the app RAM | Absent, because the stack holds no exception frame |

On the Nucleo-F411RE, the app RAM starts at `0x20004000` for a `minimum_ram_size` up to 31640 bytes,
and at `0x20008000` above that.

## Use your runs

An owner has 60 runs in a day, for all its repositories. Each board of a push is one run, so each push
to `main` and each push to a pull request uses five runs. A new push to a pull request replaces its
queued job. A cancelled or expired job counts as a run. To keep a commit from a run, add `[skip ci]`
to its message. Do not use `paths-ignore` with a required check, because GitHub leaves that check
pending for a skipped workflow. The step prints the runs that you have left, for example
`52 of 60 runs left today`.

## The rules of a run

- A run has 10 s from the boot line to the exit line, and a sleep counts. The run ends after that
  time.
- `cycles` must not time a section that sleeps. The CPU sleeps in `WFI`, and on the Nucleo-F411RE
  the debug probe controls whether `CYCCNT` counts there. Time such a section with the ticks of the
  alarm driver, driver number `0x0`. Command 1 of that driver gives the tick rate.
- On the Nucleo-F411RE, a probe reset halts the core for about 24 ms. The alarm counts through the
  halt, and `CYCCNT` does not. An app that compares the two must wait 100 ms after the reset.
- A timed section starts from a cold cache. To time it warm, run it one time before you time it.
- The kernel runs a timer at the end of each timeslice: 100 ms, and 40 ms on the Nucleo-H753ZI. A
  task above the timeslice includes kernel time. The `timeslices` field of the exit line gives the count.
- A pull request from a fork or from Dependabot gets no sign-in token from GitHub. The action prints
  a notice, the check stays green, and the boards run after the merge.

The app prints the lines of the [HILShare contract](https://github.com/hilshare/action/blob/main/SPECS.md).
The app decides `PASS` or `FAIL`. HILShare copies that verdict to the exit code. The
[action](https://github.com/hilshare/action) gives the exit codes and the limits, and each run accepts
the [terms](https://github.com/hilshare/action/blob/main/TERMS.md).

## Output

A run on a Nucleo-F411RE with HILShare kernel `0.4.1`. `␞` is the byte `0x1E`. The kernel prints the
lines that start with `␞`, and the app prints the other lines. The other boards print the same
lines with their own figures.

```
␞HILSHARE_KERNEL_BOOT version=0.4.1 clock_hz=100000000
␞HILSHARE_KERNEL_APP_START name=my-app
HILSHARE_START_EXECUTION
HILSHARE_FIRMWARE=0.1.0
running crc32
HILSHARE_CHECK name=crc32 status=PASS answer=414fa339 cycles=2731 us=27.31 overhead_us=16.55 budget_us=31 stack_bytes=476
HILSHARE_CHECKS_PASSED=1/1
HILSHARE_RESULT=PASS
␞HILSHARE_KERNEL_APP_EXIT name=my-app code=0 flash=32768 ram=32768 stack=576 heap=0 grants=1196 syscalls=37 timeslices=0
```

## Budgets

A budget is optional. Each budget here is `ceil(1.1 × us)` of a figure on its board, except the
budget of the Nucleo-H753ZI. With more than one board, the step summary gives this figure for
each check. On HILShare kernel `0.4.1`, each figure is below its budget.

The nRF52840-DK and the Nucleo-H753ZI are slow for now. Their kernels keep the flash cache
(nRF52840-DK) and the data cache (Nucleo-H753ZI) off, so on the Nucleo-H753ZI the time of a check
also moves with the addresses of the code and the data. A library that you add moves them. The
fix of both is on my list. Until then, the Nucleo-H753ZI budget of `crc32` is 30 µs.

Measure each budget again after a change to the compiler, the kernel version, the libtock-c commit
or the flags in `board/Makefile`. A kernel change can turn a budget red with no
commit of yours, and the release notes of the
[action](https://github.com/hilshare/action/releases) give each kernel change.

In about one run in ten, `overhead_us` is up to 0.7 µs higher, and `us` is lower by the same amount.
Set a budget from the value that most runs give.

| Task | Board | `us` | `budget_us` |
|---|---|---|---|
| `crc32` | Nucleo-F411RE | 27.28 | 31 |
| `crc32` | Raspberry Pi Pico 2 | 29.10 | 33 |
| `crc32` | XIAO ESP32-C3 | 33.01 | 37 |
| `crc32` | nRF52840-DK | 103.54 | 114 |
| `crc32` | Nucleo-H753ZI | 8.58 | 30 |

## Show your results

All green? Show your results in
[Show and tell](https://github.com/orgs/hilshare/discussions/categories/show-and-tell), and add the
badge to your README. Did HILShare help a paper, a class or a blog post?
[Cite it](https://github.com/hilshare/action#cite-hilshare).

## Licence

Apache License 2.0, in [LICENSE](LICENSE).
