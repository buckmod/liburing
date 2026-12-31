http_archive(
    name = "source",
    urls = ["https://codeload.github.com/axboe/liburing/tar.gz/refs/tags/liburing-2.16"],
    sha256 = "6120bdc3e5ee45ac05a55016355524c2532c3de9f62b945132b723ddf0d7604a",
    strip_prefix = "liburing-liburing-2.16",
    type = "tar.gz",
    sub_targets = {
        "lib": ["src/{}.c".format(name) for name in ["setup", "queue", "register", "syscall", "version"]],
        "map": ["src/liburing.map"],
        "src": ["src"],
        "test": ["test"],
        "version": ["test/version.c"],
        "sq-full-cpp": ["test/sq-full-cpp.cc"],
    } | {name: ["test/{}.c".format(name)] for name in ["nop", "sq-full", "sq-space_left", "cq-ready", "cq-peek-batch"]},
    visibility = ["//tests/..."],
)

cxx_genrule(
    name = "configure",
    srcs = ["configure.sh"],
    cmd = """bash "$SRCDIR/configure.sh" "$(location :source)" "$OUT" $(cc) $(cxx) $(cppflags) $(cflags)""",
    outs = {"include": ["include"], "private": ["private"]},
)

prebuilt_cxx_library(
    name = "headers",
    header_only = True,
    header_dirs = [":configure[include]"],
)

prebuilt_cxx_library(
    name = "internal",
    header_only = True,
    header_dirs = [":configure[private]", ":source[src]"],
    exported_preprocessor_flags = [
        "-D_GNU_SOURCE",
        "-D_LARGEFILE_SOURCE",
        "-D_FILE_OFFSET_BITS=64",
        "-include",
        "config-host.h",
    ],
    visibility = ["//tests/..."],
)

cxx_library(
    name = "uring",
    srcs = [":source[lib]"],
    deps = [":internal"],
    exported_deps = [":headers"],
    preprocessor_flags = ["-DLIBURING_INTERNAL"],
    linker_flags = [
        "-Wl,--as-needed",
        "-Wl,--version-script=$(location :source[map])",
    ],
    soname = "liburing.so.2",
    visibility = ["PUBLIC"],
)
