# liburing for Buckmod

Use `liburing//:uring` to compile against `<liburing.h>` and link
liburing on Linux. The target supports static and shared linkage. The
shared object uses the upstream symbol version script and SONAME
`liburing.so.2`.

For a checkout under `vendor/liburing`, add this entry to the root
`MODULE.bzl` dependencies and run `./buck2 mod resolve`.

```python
"liburing": local("vendor/liburing", package = "buckmod/liburing"),
```

To install from the Registry, use `./buckmod add buckmod/liburing@2.16.0.1 --yes`.
The first three version fields represent upstream 2.16 with a zero patch.

## Boost.Asio

The application chooses its Asio backend. For example, this target
uses io_uring as the default backend with Boost.Asio 1.93.

```python
cxx_binary(
    name = "client",
    srcs = ["client.cc"],
    preprocessor_flags = [
        "-DBOOST_ASIO_HAS_IO_URING=1",
        "-DBOOST_ASIO_DISABLE_EPOLL=1",
    ],
    deps = ["boost.asio//:asio_core", "liburing//:uring"],
)
```

Keep these definitions consistent across translation units that use
Asio together. Omit `BOOST_ASIO_DISABLE_EPOLL` to keep epoll available.
Asio checks for Linux UAPI headers at least as recent as 5.10 when
io_uring is enabled. The running kernel and process policy must also
allow io_uring.

## Build profile

Buck2 verifies the [liburing 2.16 archive](https://github.com/axboe/liburing/tree/liburing-2.16)
by SHA-256. The upstream configure script runs with `--use-libc` to
generate the target's compatibility, version and private configuration
headers. Prelude compiles the C sources, archives the objects and links
the shared library. The port exposes the standard C API.

Use a Linux C/C++ toolchain with Prelude's `cxx_genrule` placeholders,
a genrule toolchain, GNU Make and kernel headers. The Buck2 C++ Starter
provides the toolchain registrations. For standalone development,
install DotSlash, binutils and either Clang with LLVM tools and LLD or
GCC with its C++ driver under `/usr`.

## Verify

The version test and C++ probe work in environments that block
`io_uring_setup`. The independent consumer checks the public API,
runtime version and ELF dependencies for both link styles.

```sh
./buck2 mod check
for cc in clang gcc; do
    ./buck2 test //tests: -c cxx.compiler="$cc"
    tests/consumer.sh "$cc"
done
```

On a host that allows queue creation, run the upstream submission and
completion queue tests as well.

```sh
./buck2 test //tests/kernel: -c cxx.compiler=clang
./buck2 test //tests/kernel: -c cxx.compiler=gcc
```
