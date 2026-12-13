#!/usr/bin/env bash
# The waits in dfu_enter_recovery (issue 38).
#
# Part 1 replays the Recovery/dfu.c lines of linux-create/edits/MobileRestoreCore.txt against an
# excerpt of idevicerestore's source, the way linux-create/sync-sources.sh does, and checks what
# they produce. Part 2 compiles the overlay header's VPHONE_LINUX_WAIT_UNTIL and runs it against
# the event orders that the report and the code allow.
set -Eeuo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
edits=$repo/linux-create/edits/MobileRestoreCore.txt
header=$repo/linux-create/overlay/MobileRestoreCore/Core/vphone_linux_timeout.h
temporary=$(mktemp -d)
trap 'rm -rf -- "$temporary"' EXIT
failures=0
check() { # check <description> <condition-as-command...>
  local what=$1
  shift
  if "$@"; then
    printf 'ok   %s\n' "$what"
  else
    printf 'FAIL %s\n' "$what"
    failures=$((failures + 1))
  fi
}

# Part 1: the edits, against the lines they are written for.
cat > "$temporary/dfu.c" <<'SOURCE'
/* An excerpt of idevicerestore's Recovery/dfu.c, with the first lines kept as they are there:
 * the edits address line numbers as well as text. sync-sources.sh is what checks the edits
 * against the true source; it stops the build when one of them does not apply. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <libirecovery.h>
#include <libtatsu/tss.h>
#include "common.h"
#include "dfu.h"
#include "recovery.h"
#include "idevicerestore.h"
/* 13 */
/* 14 */
/* 15 */
/* 16 */
/* 17 */
/* 18 */
/* 19 */
/* 20 */
/* 21 */
/* 22 */
/* 23 */
/* 24: the include for the overlay header is appended after this line */

int dfu_enter_recovery(struct idevicerestore_client_t* client, plist_t build_identity)
{
	if (client->build_major > 8) {
		/* reconnect */
		logger(LL_DEBUG, "Waiting for device to disconnect...\n");
		cond_wait_timeout(&client->device_event_cond, &client->device_event_mutex, 10000);
		if (client->mode != MODE_UNKNOWN || (client->flags & FLAG_QUIT)) {
			return -1;
		}
		logger(LL_DEBUG, "Waiting for device to reconnect...\n");
		cond_wait_timeout(&client->device_event_cond, &client->device_event_mutex, 10000);
		if ((client->mode != MODE_DFU && client->mode != MODE_RECOVERY) || (client->flags & FLAG_QUIT)) {
			return -1;
		}
		/* get nonce */
	}
}
SOURCE
applied=0
tr -d '\r' < "$edits" > "$temporary/edits.txt"
while IFS=$'\t' read -r file expression; do
  case "$file" in \#* | "") continue ;; esac
  [ "$file" = "Recovery/dfu.c" ] || continue
  sed -E "$expression" "$temporary/dfu.c" > "$temporary/dfu.c.new"
  if cmp -s "$temporary/dfu.c" "$temporary/dfu.c.new"; then
    printf 'FAIL edit did not apply: %s\n' "$expression"
    failures=$((failures + 1))
  fi
  mv "$temporary/dfu.c.new" "$temporary/dfu.c"
  applied=$((applied + 1))
done < "$temporary/edits.txt"
check "every Recovery/dfu.c edit changed the source ($applied of them)" test "$applied" -ge 4
check "the wait for the device to go loops against its deadline" \
  grep -q 'VPHONE_LINUX_WAIT_UNTIL(&client->device_event_cond, &client->device_event_mutex, vphone_linux_timeout(10000), client->mode == MODE_UNKNOWN || client->mode == MODE_RECOVERY' "$temporary/dfu.c"
check "the wait for it to come back loops too, and is skipped once it is back" \
  grep -q 'if (client->mode == MODE_UNKNOWN) VPHONE_LINUX_WAIT_UNTIL(.*client->mode == MODE_DFU || client->mode == MODE_RECOVERY' "$temporary/dfu.c"
check "recovery mode after the first wait counts as gone and back" \
  grep -q 'if ((client->mode != MODE_UNKNOWN && client->mode != MODE_RECOVERY) ||' "$temporary/dfu.c"
check "no plain cond_wait_timeout is left in dfu_enter_recovery" \
  bash -c '! grep -qE "^[[:space:]]*cond_wait_timeout\(" "$1"' _ "$temporary/dfu.c"

# Part 2: the macro, against the event orders.
if ! command -v cc > /dev/null; then
  printf 'skip the macro itself: no C compiler\n'
  [ "$failures" -eq 0 ] || exit 1
  exit 0
fi
cat > "$temporary/wait.c" <<SOURCE
#include "$header"
SOURCE
cat >> "$temporary/wait.c" <<'SOURCE'
#include <pthread.h>
#include <stdio.h>
#include <string.h>

/* As idevicerestore waits: one condition for every device event, a timeout in milliseconds. */
static pthread_mutex_t mutex = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t cond = PTHREAD_COND_INITIALIZER;
static int mode; /* 1 DFU, 0 gone, 2 recovery, as MODE_DFU, MODE_UNKNOWN, MODE_RECOVERY */

static void cond_wait_timeout(pthread_cond_t *c, pthread_mutex_t *m, unsigned int ms)
{
    struct timespec until;
    clock_gettime(CLOCK_REALTIME, &until);
    until.tv_sec += ms / 1000;
    until.tv_nsec += (long)(ms % 1000) * 1000000;
    if (until.tv_nsec >= 1000000000) {
        until.tv_sec += 1;
        until.tv_nsec -= 1000000000;
    }
    pthread_cond_timedwait(c, m, &until);
}

static void post(int new_mode)
{
    pthread_mutex_lock(&mutex);
    mode = new_mode;
    pthread_cond_signal(&cond);
    pthread_mutex_unlock(&mutex);
}

struct plan {
    const char *name;
    int first;         /* the event that comes first, or -1 for none */
    int then;          /* the event after it, or -1 for none */
    unsigned delay_ms; /* how long before the second event */
    int together;      /* both under one hold of the mutex, so neither can be read between them */
};

static void *events(void *argument)
{
    const struct plan *plan = argument;
    struct timespec nap = { 0, 30 * 1000000 };
    nanosleep(&nap, NULL);
    if (plan->together) {
        /* Issue 38: over USB/IP both device events are handled before the waiting thread runs
         * again, so it never sees the mode between them. */
        pthread_mutex_lock(&mutex);
        mode = plan->first;
        pthread_cond_signal(&cond);
        mode = plan->then;
        pthread_cond_signal(&cond);
        pthread_mutex_unlock(&mutex);
        return NULL;
    }
    if (plan->first >= 0) {
        post(plan->first);
    }
    if (plan->then >= 0) {
        struct timespec second = { plan->delay_ms / 1000, (long)(plan->delay_ms % 1000) * 1000000 };
        nanosleep(&second, NULL);
        post(plan->then);
    }
    return NULL;
}

/* Returns the mode the wait ended on; *spent is how long it took, in milliseconds. */
static int run(const struct plan *plan, uint64_t *spent)
{
    pthread_t thread;
    uint64_t started;
    int ended;
    mode = 1;
    pthread_create(&thread, NULL, events, (void *)plan);
    pthread_mutex_lock(&mutex);
    started = vphone_linux_now_ms();
    VPHONE_LINUX_WAIT_UNTIL(&cond, &mutex, 1000, mode == 0 || mode == 2);
    *spent = vphone_linux_now_ms() - started;
    ended = mode;
    pthread_mutex_unlock(&mutex);
    pthread_join(thread, NULL);
    return ended;
}

/* What the single wait did before: one cond_wait_timeout, then read the mode. Kept so the
 * difference the fix makes is visible, and so a change that quietly brings it back is caught. */
static int run_single_wait(const struct plan *plan, uint64_t *spent)
{
    pthread_t thread;
    uint64_t started;
    int ended;
    mode = 1;
    pthread_create(&thread, NULL, events, (void *)plan);
    pthread_mutex_lock(&mutex);
    started = vphone_linux_now_ms();
    cond_wait_timeout(&cond, &mutex, 1000);
    *spent = vphone_linux_now_ms() - started;
    ended = mode;
    pthread_mutex_unlock(&mutex);
    pthread_join(thread, NULL);
    return ended;
}

int main(void)
{
    struct plan plans[] = {
        /* The device goes, and the wait ends there: the order the code was written for. */
        { "it goes, and the wait ends on that", 0, 2, 50, 0 },
        /* Issue 38: both events are handled before the waiting thread runs again. */
        { "both events land before the wait reads the mode", 0, 2, 0, 1 },
        /* The same, with only the arrival seen. */
        { "only the arrival in recovery is seen", 2, -1, 0, 0 },
        /* An unrelated device event, or a spurious wakeup, while nothing has changed. */
        { "a wakeup with nothing changed, then it goes", 1, 0, 200, 0 },
        /* Nothing happens at all: the wait must spend its budget, not return at once. */
        { "nothing happens", -1, -1, 0, 0 },
    };
    int expected[] = { 0, 2, 2, 0, 1 };
    int failures = 0;
    size_t i;
    for (i = 0; i < sizeof(plans) / sizeof(plans[0]); i++) {
        uint64_t spent = 0;
        int ended = run(&plans[i], &spent);
        int ok = ended == expected[i];
        if (ok && expected[i] == 1) {
            ok = spent >= 900; /* it waited for the deadline instead of giving up early */
        }
        if (ok && expected[i] != 1) {
            ok = spent < 900;  /* it returned as soon as the mode was right */
        }
        printf("%s %s (ended in mode %d after %llu ms)\n", ok ? "ok  " : "FAIL",
               plans[i].name, ended, (unsigned long long)spent);
        failures += !ok;
    }
    /* The two orders the single wait got wrong. Upstream's check after that wait was
     * `client->mode != MODE_UNKNOWN`, so any mode but "gone" ended the restore with "Device did
     * not disconnect": in one it read "back in recovery", in the other it read "still in DFU"
     * because an unrelated wakeup woke it. The ordinary order follows, to show the single wait
     * was right about that one. */
    {
        int bad[] = { 1, 3 };
        size_t k;
        for (k = 0; k < sizeof(bad) / sizeof(bad[0]); k++) {
            uint64_t spent = 0;
            int ended = run_single_wait(&plans[bad[k]], &spent);
            int ok = ended != 0; /* upstream wanted "gone" and ended the restore otherwise */
            printf("%s the single wait still gets \"%s\" wrong (mode %d after %llu ms)\n",
                   ok ? "ok  " : "FAIL", plans[bad[k]].name, ended, (unsigned long long)spent);
            failures += !ok;
        }
        {
            uint64_t spent = 0;
            int ended = run_single_wait(&plans[0], &spent);
            int ok = ended == 0;
            printf("%s the single wait was right about the ordinary order (mode %d)\n",
                   ok ? "ok  " : "FAIL", ended);
            failures += !ok;
        }
    }
    return failures != 0;
}
SOURCE
cc -O1 -Wall -Wextra -Werror -o "$temporary/wait" "$temporary/wait.c" -lpthread
if "$temporary/wait"; then
  printf 'ok   the macro waits for the mode it was given, not for one event\n'
else
  printf 'FAIL the macro did not behave as stated\n'
  failures=$((failures + 1))
fi

[ "$failures" -eq 0 ] || { printf '%d check(s) failed\n' "$failures"; exit 1; }
printf 'all checks passed\n'
