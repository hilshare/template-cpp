# HILShare template for C and C++

This repository holds a Tock app in C++ for the [HILShare](https://github.com/hilshare/action)
boards. A library in C works the same way, through `board/main.cc`. Each push to `main` builds the
app on a hosted runner and runs it on five physical boards: a Nucleo-F411RE, a Raspberry Pi Pico 2,
a XIAO ESP32-C3, an nRF52840-DK and a Nucleo-H753ZI. The result is a check on your commit. You need no board, no token and no secret.

## Use

For a new repository:

1. Select **Use this template** on GitHub. The first push starts a run on each board.
2. Replace `text`, `crc32` and the check in `board/main.cc` with your own checks.
3. Add your own copyright line for your own code. `LICENSE` stays with this code.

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
CMake project to `CPPFLAGS`. The name `my-app` can stay. To change it, change `PACKAGE_NAME` in
`board/Makefile` and the `app` path in `board.yml`.

To run on fewer boards, remove the board from `board` in `board.yml`, from the loop of
`board/build-tab.sh`, and from `HILSHARE_ELFS` in `board/Makefile`.

## Build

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

`build-tab.sh` runs `make` one time for each board, with `HILSHARE_BOARD` set to the board name, then
`make tab` puts the five TBFs in one TAB:

| Board | TBF name | Code |
|---|---|---|
| `nucleo-f411re` | `cortex-m4` | Position-independent |
| `raspberry-pi-pico-2` | `cortex-m4.0x10040080.0x20008000` | Position-independent |
| `xiao-esp32c3` | `rv32imc.0x42100080.0x3FCA0000` | Code at `0x42100080`, RAM at `0x3FCA0000` |
| `nrf52840-dk` | `cortex-m4.0x00040080.0x20010000` | Position-independent |
| `nucleo-h753zi` | `cortex-m7` | Position-independent, for the Cortex-M7 |

Each board has its own build directory, `board/build/<board>/`, because each build has its own board
define. `Makefile` sets `KERNEL_MINOR_VERSION := 3`, the version that the Tock release-2.3.0 kernel
reports. A TAB with another value fails preflight, and the sentence names the correction.

## What a run can test

A run tests code that computes. The kernel gives an app a console, a cycle counter, the clock rate
and an alarm. The app runs unprivileged, in its own flash and RAM. It cannot use a peripheral, an
interrupt or a register of the core, and such an access faults. A driver, an RTOS or a HAL does not
run here.

| Limit | Nucleo-F411RE | Raspberry Pi Pico 2 | XIAO ESP32-C3 | nRF52840-DK | Nucleo-H753ZI |
|---|---|---|---|---|---|
| Core | Cortex-M4F at 100 MHz | Cortex-M33 at 150 MHz | RV32IMC at 160 MHz | Cortex-M4F at 64 MHz | Cortex-M7 at 400 MHz |
| Flash, with the TBF header | 256 KB | 512 KB | 512 KB | 256 KB | 512 KB |
| RAM for the stack, the heap and the static data, as `minimum_ram_size` | 64408 bytes | 498552 bytes | 256448 bytes | 129944 bytes | 64184 bytes |
| Stack | 16 KB, with `STACK_SIZE` in `board/Makefile` | The same | The same | The same | The same |
| Heap | 8 KB, with `APP_HEAP_SIZE` in `board/Makefile` | The same | The same | The same | The same |
| Time | 10 s, about 10⁹ cycles | 10 s, about 1.5 × 10⁹ cycles | 10 s, about 1.6 × 10⁹ cycles | 10 s, about 6.4 × 10⁸ cycles | 10 s, about 4 × 10⁹ cycles |
| Console | A check takes about 2.5 ms, so one run holds about 3900 checks | Not measured | Not measured | Not measured | Not measured |

- Above the RAM limit of a board, the run on that board ends at exit 2, and the sentence gives the
  limit. The Nucleo-F411RE sets the limit of an app that runs on the five boards.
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
- A `Budget` has one limit in microseconds for each board, in the order Nucleo-F411RE, Raspberry Pi
  Pico 2, XIAO ESP32-C3, nRF52840-DK, Nucleo-H753ZI:

  ```cpp
  constexpr Budget parse_budget{40, 30, 35, 120, 10};
  ```

- An answer can be a number or a `bool`. Another type needs an overload of `format_answer`.
- To test more than one value, return a `bool`:

  ```cpp
  check(run, "parse", true, [] { return parse("1") == 1 && parse("2") == 2; });
  ```

- To test many values in one line of the log, return a count of the failures.
- `keep` holds a value in the timed section, out of the reach of the optimizer.
- A name and a result cannot hold a space. Each one that does ends the run at exit 7.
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
   check(run, "sha256_abc", uint32_t{0xBA7816BF}, [] {
     const unsigned char input[] = {'a', 'b', 'c'};
     keep(input);
     unsigned char digest[32];
     mbedtls_sha256(input, sizeof(input), digest, 0);
     keep(digest);
     return (uint32_t{digest[0]} << 24) | (uint32_t{digest[1]} << 16) | (uint32_t{digest[2]} << 8)
            | uint32_t{digest[3]};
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
| 2 | The TAB fails preflight | The sentence names the correction |
| 5 | The kernel did not load the app, or the app did not start a run | The sentence gives the reason of the kernel. With no reason, look for a fault in code that runs before `main` |
| 6 | The run did not end | A failed `assert` prints its file and its line. After a hang, the last `running` line names the check |
| 7 | A line that HILShare cannot read | A name or a result holds a space |
| 8 | Three attempts gave no verdict | The app printed no `HILSHARE_START_EXECUTION` and did not exit. Look for a hang before the first check |
| 9 | The app faulted | Read `reason`, `addr` and `pc` on the fault line |

Each board gives its own exit code, and the step summary has one section for each board. An `assert`
ends the run, so the later checks do not run. The check lines above it stay in the log.

To find the source line of a fault, download the artifact `my-app-elf` from the workflow run, then
run the command of the board with the value of `pc`. A Cortex-M app links at `0x80000000`, and it
runs from 128 bytes after the start of the app flash. The XIAO app runs at its link address:

```sh
arm-none-eabi-addr2line -f -i -C -e cortex-m4.elf $(printf '0x%x' $((<pc> - 0x08040080 + 0x80000000)))
arm-none-eabi-addr2line -f -i -C -e cortex-m4.0x10040080.0x20008000.elf $(printf '0x%x' $((<pc> - 0x10040080 + 0x80000000)))
riscv64-unknown-elf-addr2line -f -i -C -e rv32imc.0x42100080.0x3FCA0000.elf <pc>
arm-none-eabi-addr2line -f -i -C -e cortex-m4.0x00040080.0x20010000.elf $(printf '0x%x' $((<pc> - 0x00040080 + 0x80000000)))
arm-none-eabi-addr2line -f -i -C -e cortex-m7.elf $(printf '0x%x' $((<pc> - 0x08100080 + 0x80000000)))
```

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
pending for a skipped workflow.

## The rules of a run

- A run has 10 s from the boot line to the exit line, and a sleep counts. The run ends after that
  time.
- `cycles` must not time a section that sleeps. The CPU sleeps in `WFI`, and on the Nucleo-F411RE
  the debug probe controls whether `CYCCNT` counts there. Time such a section with the ticks of the
  alarm driver, driver number `0x0`. Command 1 of that driver gives the tick rate.
- On the Nucleo-F411RE, a probe reset halts the core for about 24 ms. The alarm counts through the
  halt, and `CYCCNT` does not. An app that compares the two must wait 100 ms after the reset.
- A timed section starts from a cold cache. To time it warm, run it one time before you time it.
- The kernel runs a timer at the end of each 100 ms timeslice, so a task above 100 ms includes kernel
  time. The `timeslices` field of the exit line gives the count.
- A pull request from a fork or from Dependabot gets no OIDC token. Its check is the build, and its
  board run comes after the merge. Refer to `.github/workflows/board.yml`.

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
budget of the Nucleo-H753ZI. On HILShare kernel `0.4.1`, each figure is below its budget. The
Nucleo-H753ZI budget is 30 µs, because its kernel keeps the D-cache off. There, the time of `crc32`
changes with the addresses of the code and the data, and a library that you add moves these
addresses.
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

## Licence

Apache License 2.0. Refer to [LICENSE](LICENSE).
