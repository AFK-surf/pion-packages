#ifndef SIM_FAULT_VFS_H
#define SIM_FAULT_VFS_H

#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#ifdef __cplusplus
extern "C" {
#endif

#define SIMFAULT_SECTOR_SIZE 512

typedef enum {
    SIMFAULT_OP_NONE = 0,
    SIMFAULT_OP_ANY = 1,
    SIMFAULT_OP_READ = 2,
    SIMFAULT_OP_WRITE = 3,
    SIMFAULT_OP_SYNC = 4
} SimFaultOp;

typedef enum {
    SIMFAULT_ERR_NONE = 0,
    SIMFAULT_ERR_EIO = 1,
    SIMFAULT_ERR_ENOSPC = 2
} SimFaultErrno;

typedef struct {
    uint64_t io_count;
    uint64_t read_count;
    uint64_t write_count;
    uint64_t sync_count;
    uint64_t injected_faults;
    int outcome_unknown;
    uint64_t open_handles;
    uint64_t crash_gen;
    uint64_t fail_at_io;
    SimFaultOp fail_op;
    SimFaultErrno fail_errno;
} SimFaultStatus;

/* Register the "simfault" SQLite VFS (non-default). Returns SQLITE_OK on success. */
int simfault_vfs_register(void);

/* Reset all in-memory files, fault counters, and fault injection settings. Refuses (-1) if handles are open. */
int simfault_reset(void);

/* Configure deterministic fault injection. fail_at_io == 0 disables injection. */
void simfault_set_fault(uint64_t fail_at_io, SimFaultOp op, SimFaultErrno err);

/* Query current fault injector telemetry, live handle count, and OutcomeUnknown status. */
void simfault_get_status(SimFaultStatus *out);

/* Return non-zero if any live simfault VFS handle is currently open. */
int simfault_has_open_handles(void);

/*
 * Simulate power-loss crash on the in-memory disk and freeze pre-crash handles:
 * - Increments crash_gen so any still-open pre-crash handles become detached zombies
 *   whose subsequent writes/truncates/syncs cannot mutate the frozen disk.
 * - Reclaims DELETEONCLOSE / anonymous temporary file slots (immediately if unreferenced,
 *   or via pending_delete as soon as zombie handles close), preventing slot leaks across
 *   repeated temp_store=FILE crash cycles.
 * - mode == 0 (drop_unsynced): discard all unsynced writes/truncates across matching files.
 * - mode == 1 (reorder_subset): deterministically pick a subset of pending unsynced ops
 *   (writes & truncates), Fisher-Yates shuffle them out of order using `seed`, and apply
 *   them onto the durable image.
 * - mode == 2 (tear_sector): for matching files, revert to durable, then apply ONLY the
 *   first `good_bytes` (0 < good_bytes < 512) of the latest unsynced write overlapping
 *   `sector_idx`. Only counts a file in the return value if `good_bytes > 0` and an
 *   overlapping pending write actually wrote >= 1 byte into that sector.
 */
int simfault_crash(int mode, const char *path, uint64_t seed, uint64_t sector_idx, size_t good_bytes);

/* Stream a properly JSON-escaped array describing all in-memory files directly to `out`. */
void simfault_print_files_json(FILE *out);

/* Read raw durable or volatile bytes of a file in simfault (caller frees *out_buf). Returns 0 on success. */
int simfault_read_durable(const char *path, uint8_t **out_buf, size_t *out_len);
int simfault_read_volatile(const char *path, uint8_t **out_buf, size_t *out_len);

#ifdef __cplusplus
}
#endif

#endif /* SIM_FAULT_VFS_H */
