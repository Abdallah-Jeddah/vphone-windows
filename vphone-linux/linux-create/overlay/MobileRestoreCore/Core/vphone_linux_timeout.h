/* vphone-linux: idevicerestore's device-event waits are sized for hardware-speed devices. Under
 * QEMU's emulation each boot stage (iBSS verifying and starting iBEC, the restore kernel coming
 * up) takes many times longer, so the waits are scaled: VPHONE_RESTORE_TIMEOUT_SCALE, default 10. */
#ifndef VPHONE_LINUX_TIMEOUT_H
#define VPHONE_LINUX_TIMEOUT_H
#include <stdint.h>
#include <stdlib.h>
#include <time.h>

static inline unsigned int vphone_linux_timeout(unsigned int ms)
{
    const char *env = getenv("VPHONE_RESTORE_TIMEOUT_SCALE");
    int scale = env && *env ? atoi(env) : 10;
    return ms * (unsigned int)(scale > 0 ? scale : 1);
}

static inline uint64_t vphone_linux_now_ms(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000u + (uint64_t)(ts.tv_nsec / 1000000);
}

/* Wait until `done` holds, or `ms` have passed, whichever comes first; the caller holds `mutex`.
 *
 * idevicerestore signals one condition variable for every device event, so a single
 * cond_wait_timeout can return for an event other than the one awaited and the caller then reads
 * a state it never waited for. Over USB/IP the device's arrival in recovery mode can be handled
 * before its departure from DFU mode, and an unrelated device, or a spurious wakeup, can wake the
 * thread while nothing has changed at all. Waiting in a loop against a deadline answers both: the
 * state is re-read after every wakeup, and the time budget is spent once, not once per event.
 *
 * `done` is read with the mutex held, as the waits around it are. */
#define VPHONE_LINUX_WAIT_UNTIL(cond, mutex, ms, done)                                 \
    do {                                                                               \
        uint64_t vl_deadline = vphone_linux_now_ms() + (uint64_t)(ms);                 \
        while (!(done)) {                                                              \
            uint64_t vl_now = vphone_linux_now_ms();                                   \
            if (vl_now >= vl_deadline) {                                               \
                break;                                                                 \
            }                                                                          \
            cond_wait_timeout((cond), (mutex), (unsigned int)(vl_deadline - vl_now));  \
        }                                                                              \
    } while (0)
#endif
