#include <liburing.h>

int main() {
    static_assert(IO_URING_VERSION_MAJOR == 2 && IO_URING_VERSION_MINOR == 16);
    io_uring_sqe sqe{};
    io_uring_prep_nop(&sqe);
    io_uring_sqe_set_data64(&sqe, 42);
    return sqe.opcode != IORING_OP_NOP || sqe.user_data != 42 ||
           io_uring_major_version() != IO_URING_VERSION_MAJOR ||
           io_uring_minor_version() != IO_URING_VERSION_MINOR;
}
