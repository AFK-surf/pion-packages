/*
 * Bare-mmap ARM64 memory-barrier stress helper for WAL -shm header publication.
 * Uses __ATOMIC_RELAXED accesses so --no-barrier genuinely exposes weak-memory
 * reordering (payload -> hdr2 and hdr2 -> hdr1) without runtime wrapper fences.
 */
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define SHM_SIZE 32768
#define HDR_WORDS 12
#define PAYLOAD_WORD_OFF (136 / 4)

static uint64_t now_ms(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (uint64_t)ts.tv_sec * 1000ULL + (uint64_t)ts.tv_nsec / 1000000ULL;
}

static void wal_cksum_le(const uint32_t *w, int nwords, uint32_t *s0, uint32_t *s1) {
  uint32_t a = 0, b = 0;
  for (int i = 0; i < nwords; i += 2) {
    a += w[i] + b;
    b += w[i + 1] + a;
  }
  *s0 = a;
  *s1 = b;
}

static void write_hdr_relaxed(uint32_t *dst, const uint32_t *src) {
  for (int i = 0; i < HDR_WORDS; i++) {
    __atomic_store_n(&dst[i], src[i], __ATOMIC_RELAXED);
  }
}

static void read_hdr_relaxed(uint32_t *dst, const uint32_t *src) {
  for (int i = 0; i < HDR_WORDS; i++) {
    dst[i] = __atomic_load_n(&src[i], __ATOMIC_RELAXED);
  }
}

int main(int argc, char **argv) {
  if (argc < 4) {
    fprintf(stderr, "usage: %s <writer|reader> <shm_path> <seconds> [--no-barrier]\n", argv[0]);
    return 2;
  }
  const char *mode = argv[1];
  const char *path = argv[2];
  uint64_t dur_ms = (uint64_t)atof(argv[3]) * 1000ULL;
  if (dur_ms < 200) dur_ms = 200;
  int use_barrier = 1;
  if (argc >= 5 && strcmp(argv[4], "--no-barrier") == 0) use_barrier = 0;

  int fd = open(path, O_RDWR | O_CREAT, 0644);
  if (fd < 0) { perror("open"); return 2; }
  if (strcmp(mode, "writer") == 0) {
    if (ftruncate(fd, SHM_SIZE) != 0) { perror("ftruncate"); return 2; }
    struct flock fl = { .l_type = F_RDLCK, .l_whence = SEEK_SET, .l_start = 128, .l_len = 1 };
    (void)fcntl(fd, F_SETLK, &fl);
  }
  uint32_t *shm = mmap(NULL, SHM_SIZE, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
  if (shm == MAP_FAILED) { perror("mmap"); return 2; }

  uint64_t end = now_ms() + dur_ms;
  if (strcmp(mode, "writer") == 0) {
    uint32_t hdr[HDR_WORDS];
    memset(hdr, 0, sizeof(hdr));
    hdr[0] = 3007000U;            /* iVersion */
    hdr[3] = 1U | (4096U << 16);  /* isInit=1, bigEndCksum=0, szPage=4096 */
    hdr[4] = 1U;                  /* mxFrame=1 */
    hdr[5] = 2U;                  /* nPage=2 */
    uint32_t seq = 1;
    uint64_t writes = 0;
    while (now_ms() < end) {
      hdr[2] = seq; /* iChange */
      wal_cksum_le(hdr, 10, &hdr[10], &hdr[11]);
      /* Payload word before copy 2, then copy 2 before copy 1. */
      __atomic_store_n(&shm[PAYLOAD_WORD_OFF], seq, __ATOMIC_RELAXED);
      if (use_barrier) __atomic_thread_fence(__ATOMIC_SEQ_CST);
      write_hdr_relaxed(&shm[HDR_WORDS], hdr);
      if (use_barrier) __atomic_thread_fence(__ATOMIC_SEQ_CST);
      write_hdr_relaxed(&shm[0], hdr);
      seq++;
      if (seq == 0) seq = 1;
      writes++;
    }
    printf("writer barrier=%d writes=%llu\n", use_barrier, (unsigned long long)writes);
    munmap(shm, SHM_SIZE);
    close(fd);
    return 0;
  }

  uint64_t reads = 0, ok = 0, bad_ck = 0, stale = 0;
  uint32_t h1[HDR_WORDS], h2[HDR_WORDS];
  while (now_ms() < end) {
    read_hdr_relaxed(h1, &shm[0]);
    if (use_barrier) __atomic_thread_fence(__ATOMIC_SEQ_CST);
    read_hdr_relaxed(h2, &shm[HDR_WORDS]);
    reads++;
    if (memcmp(h1, h2, sizeof(h1)) != 0) continue;
    if ((h1[3] & 0xffU) == 0) continue;
    uint32_t c0, c1;
    wal_cksum_le(h1, 10, &c0, &c1);
    if (c0 != h1[10] || c1 != h1[11]) { bad_ck++; continue; }
    uint32_t payload = __atomic_load_n(&shm[PAYLOAD_WORD_OFF], __ATOMIC_RELAXED);
    if ((int32_t)(payload - h1[2]) < 0) { stale++; continue; }
    ok++;
  }
  uint64_t errors = bad_ck + stale;
  printf("reader barrier=%d reads=%llu ok=%llu bad_checksum=%llu stale_payload=%llu errors=%llu\n",
         use_barrier, (unsigned long long)reads, (unsigned long long)ok,
         (unsigned long long)bad_ck, (unsigned long long)stale, (unsigned long long)errors);
  munmap(shm, SHM_SIZE);
  close(fd);
  return errors > 0 ? 1 : 0;
}
