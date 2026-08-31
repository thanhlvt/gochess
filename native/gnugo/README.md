# GNU Go engine (Hard AI, Phase 4)

Wraps [GNU Go 3.8](https://www.gnu.org/software/gnugo/) (vendored, unmodified
source, in `../gnugo-3.8/`) as `libgnugo.so` for Android, exposed to Dart via
`dart:ffi` (see `gnugo_api.h`/`gnugo_api.c` and `lib/ai/gnugo_ffi.dart`).

## ⚠️ License (GPL)

GNU Go is licensed under the **GPLv3+** (`../gnugo-3.8/COPYING`). Linking it
into this app means the app, if distributed, must either:

- be released under GPL-compatible terms with source available, **or**
- keep the GNU Go engine in a separate process communicating over IPC (not
  linked into the app binary), so only that separate component is GPL.

This is a licensing/business decision, not a technical one - resolve it
before shipping a build with Hard AI enabled. Until then, treat this as a
Phase 4 technical prototype. The documented fallback (`createHardAi` in
`lib/ai/gnugo_ffi.dart` picking `MctsAi` at 3x budget when the native
library isn't present) is a legitimate way to ship without this concern.

## Layout

- `gnugo_api.h` / `gnugo_api.c` - the thin C API this app actually calls
  (`gnugo_api_init/new_game/play_move/add_stone/generate_move`), wrapping
  GNU Go's own `init_gnugo`/`gnugo_clear_board`/`gnugo_play_move`/`genmove`/
  `add_stone` (declared in `../gnugo-3.8/engine/gnugo.h`).
- `generated/*.c` - GNU Go's pattern databases, **pre-generated** and
  checked in as plain C (see below) so the Android build never needs to run
  GNU Go's own host-only pattern-compiler tools.
- `CMakeLists.txt` - builds `libgnugo.so` for Android (wired into
  `android/app/build.gradle.kts` via `externalNativeBuild`); also builds
  fine unmodified as a *host* library (see "Testing" below).
- `test_gnugo_api.c` - a standalone smoke test (not part of `flutter test`;
  needs a host C compiler) exercising init/play/genmove/add_stone/capture
  detection directly against the built library.

## Regenerating `generated/*.c`

Only needed if `../gnugo-3.8/patterns/*.db` ever changes (it won't, unless
GNU Go itself is upgraded). These files are produced by GNU Go's own
`mkpat`/`mkeyes`/`mkmcpat`/`joseki`/`uncompress_fuseki` host tools, which
must run on the *build machine* (not Android) since they're plain code
generators, not part of the shipped engine:

```bash
cd ../gnugo-3.8
mkdir build_host && cd build_host
cmake .. -DCMAKE_C_FLAGS=-fcommon   # -fcommon works around old tentative-
make -j4                            # definition C code + modern GCC/Clang
cp patterns/*.c ../../gnugo/generated/
```

(`-fcommon` is needed for the *host* build only - GCC/Clang 10+ default to
`-fno-common`, which breaks a couple of intentionally-shared globals between
`mkpat.c`/`dfa.c`/`transform.c`. It is not needed to build `libgnugo.so`
itself.)

## Testing

Native-level sanity check (no Android device needed) - build for the host
and run `test_gnugo_api.c` against it:

```bash
cd native/gnugo
mkdir build_host_test && cd build_host_test
cmake .. && make -j4
cd ..
gcc -I. -Ibuild_host_test -o /tmp/test_gnugo test_gnugo_api.c \
    -Lbuild_host_test -lgnugo -lm -Wl,-rpath,build_host_test
LD_LIBRARY_PATH=build_host_test /tmp/test_gnugo
```

Expect `ALL OK` at the end, including a line confirming the engine found a
forced capturing move (validates move encoding, color mapping, and the
init/play/genmove sequencing all agree with `gnugo_api.h`'s contract).

Full Android integration is validated by `flutter build apk`/`flutter run`
picking up `libgnugo.so` automatically (no separate native build step) -
confirmed present for `arm64-v8a`, `armeabi-v7a`, and `x86_64` inside the
built APK.
