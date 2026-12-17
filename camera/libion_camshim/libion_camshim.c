/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * libion_camshim: legacy MTK ION (libion + libion_mtk) emulation for the chopin
 * MIUI camera HAL on a dma-heap only GKI kernel (no /dev/ion).
 *
 * userspace shim on
 * libdmabufheap (/dev/dma_heap/mtk_mm*) with the IOVA from /dev/camera-mem:
 * (CAM_MEM_ION_MAP_PA/UNMAP_PA); camera HAL only; ion_is_legacy
 * returns 1, so libcamdrv_imem, libdip_imem and the class-E libs run their
 * legacy path (mt_ion_open + ion_custom_ioctl(ION_MM_GET_IOVA, ...)).
 * Scope:
 * - Only the blobs that extract-files.py (blob_fixups) patches with
 *   replace_needed(..., "libion_camshim.so") load this library.
 * - The library is linked with -z global (DF_1_GLOBAL) so its definitions win
 *   over the same names in the AOSP libion and LineageOS libion_mtk stubs that
 *   are also in the camera process (bionic searches the global group first).
 * - ion_open()/mt_ion_open() only hand out a client to the allow-listed
 *   blobs (kAllowedCallers, checked with dladdr() on the return address).
 *   Every other caller and every fd that is not a shim client gets exactly
 *   the results of today's stubs (-1, MAP_FAILED, ion_is_legacy() == 0).
 *
 * - libmtkcam_imgbuf.so picks its whole ION/IMEM mode from
 *   BufferAllocator::CheckIonSupport(), which is hard-wired false in this ROM's
 *   libdmabufheap. imgbuf's import of that symbol is renamed to the
 *   same-length camshim_imgbuf_check_ion_support_always, exported here.
 * - An IOVA lives with the dma-buf, as the stock m4u mapping did: imgbuf maps
 *   an imported handle and frees the handle at once, then keeps using the
 *   IOVA. ion_free() therefore never unmaps; a buffer is unmapped once no fd
 *   in this process refers to it any more (gc_pins_locked).
 *
 * Struct layouts are the stock 4.14 ones (MiCode chopin-r-oss
 * drivers/staging/android/uapi/ion.h and ion/mtk/ion_drv.h), arm64 LP64.
 * Secure heaps, cache pools and /proc/m4u are not supported.
 */

#define LOG_TAG "libion_camshim"

#include <BufferAllocator/BufferAllocatorWrapper.h>
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/ioctl.h>
#include <log/log.h>
#include <pthread.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

#define EXPORT __attribute__((visibility("default")))

typedef int ion_user_handle_t;

/* ------------------------------------------------------------------------- */
/* Stock 4.14 legacy ION ABI (local copies, layout checked below).           */
/* ------------------------------------------------------------------------- */

#define ION_FLAG_CACHED 1

/* drivers/staging/android/ion/mtk/mtk_ion.h (4.14) heap types used as mask bits. */
#define ION_HEAP_TYPE_SYSTEM 0
#define ION_HEAP_TYPE_SYSTEM_CONTIG 1
#define ION_HEAP_TYPE_MULTIMEDIA 10
#define ION_HEAP_TYPE_FB 11
#define ION_HEAP_TYPE_MULTIMEDIA_FOR_CAMERA 12
#define ION_HEAP_TYPE_MULTIMEDIA_SEC 13
#define ION_HEAP_TYPE_MULTIMEDIA_PROT 16
#define ION_HEAP_TYPE_MULTIMEDIA_SDSP_SHARED 22
#define ION_HEAP_MASK(t) (1u << (t))
/* MULTIMEDIA_SEC 13 and PROT 16 .. SDSP_SHARED 22 (mtk_ion.h L20-27). */
#define ION_HEAP_SECURE_MASK                                                  \
    (ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA_SEC) |                            \
     ((ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA_SDSP_SHARED + 1) - 1) &         \
      ~(ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA_PROT) - 1)))
#define ION_HEAP_NONSECURE_MASK                                                     \
    (ION_HEAP_MASK(ION_HEAP_TYPE_SYSTEM) | ION_HEAP_MASK(ION_HEAP_TYPE_SYSTEM_CONTIG) | \
     ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA) | ION_HEAP_MASK(ION_HEAP_TYPE_FB) |       \
     ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA_FOR_CAMERA))

enum ION_CMDS { ION_CMD_SYSTEM, ION_CMD_MULTIMEDIA, ION_CMD_MULTIMEDIA_SEC };

enum ION_MM_CMDS {
    ION_MM_CONFIG_BUFFER,
    ION_MM_SET_DEBUG_INFO,
    ION_MM_GET_DEBUG_INFO,
    ION_MM_SET_SF_BUF_INFO,
    ION_MM_GET_SF_BUF_INFO,
    ION_MM_CONFIG_BUFFER_EXT,
    ION_MM_ACQ_CACHE_POOL,
    ION_MM_QRY_CACHE_POOL,
    ION_MM_GET_IOVA,
    ION_MM_GET_IOVA_EXT,
};

enum ION_SYS_CMDS {
    ION_SYS_CACHE_SYNC,
    ION_SYS_GET_PHYS,
    ION_SYS_GET_CLIENT,
    ION_SYS_SET_HANDLE_BACKTRACE,
    ION_SYS_SET_CLIENT_NAME,
    ION_SYS_DMA_OP,
};

enum ION_CACHE_SYNC_TYPE {
    ION_CACHE_CLEAN_BY_RANGE,
    ION_CACHE_INVALID_BY_RANGE,
    ION_CACHE_FLUSH_BY_RANGE,
    ION_CACHE_CLEAN_BY_RANGE_USE_PA,
    ION_CACHE_INVALID_BY_RANGE_USE_PA,
    ION_CACHE_FLUSH_BY_RANGE_USE_PA,
    ION_CACHE_CLEAN_ALL,
    ION_CACHE_INVALID_ALL,
    ION_CACHE_FLUSH_ALL,
};

enum ION_DMA_TYPE {
    ION_DMA_MAP_AREA,
    ION_DMA_UNMAP_AREA,
    ION_DMA_MAP_AREA_VA,
    ION_DMA_UNMAP_AREA_VA,
    ION_DMA_FLUSH_BY_RANGE,
    ION_DMA_FLUSH_BY_RANGE_USE_VA,
    ION_DMA_CACHE_FLUSH_ALL,
};

enum ION_DMA_DIR { ION_DMA_FROM_DEVICE, ION_DMA_TO_DEVICE, ION_DMA_BIDIRECTIONAL };

#define ION_MM_DBG_NAME_LEN 48
#define ION_MM_SF_BUF_INFO_LEN 16

union ion_legacy_handle {
    int handle;
    void* kernel_handle;
};

struct ion_sys_cache_sync_param {
    union ion_legacy_handle h;
    void* va;
    unsigned int size;
    enum ION_CACHE_SYNC_TYPE sync_type;
    unsigned long long iova;
};

struct ion_dma_param {
    union ion_legacy_handle h;
    void* va;
    unsigned int size;
    enum ION_DMA_TYPE dma_type;
    enum ION_DMA_DIR dma_dir;
};

struct ion_sys_get_phys_param {
    union ion_legacy_handle h;
    unsigned long phy_addr;
    unsigned long len;
};

struct ion_sys_client_name {
    char name[ION_MM_DBG_NAME_LEN];
};

struct ion_sys_get_client_param {
    unsigned int client;
};

struct ion_sys_record_param {
    pid_t group_id;
    pid_t pid;
    unsigned int action;
    unsigned int address_type;
    unsigned int address;
    unsigned int length;
    unsigned int backtrace[10];
    unsigned int backtrace_num;
    void* handle;
    void* client;
    void* buffer;
    void* file;
    int fd;
};

struct ion_sys_data {
    enum ION_SYS_CMDS sys_cmd;
    union {
        struct ion_sys_cache_sync_param cache_sync_param;
        struct ion_sys_get_phys_param get_phys_param;
        struct ion_sys_get_client_param get_client_param;
        struct ion_sys_client_name client_name_param;
        struct ion_sys_record_param record_param;
        struct ion_dma_param dma_param;
    };
};

struct ion_mm_config_buffer_param {
    union ion_legacy_handle h;
    int module_id;
    unsigned int security;
    unsigned int coherent;
    unsigned int reserve_iova_start;
    unsigned int reserve_iova_end;
};

struct ion_mm_buf_debug_info {
    union ion_legacy_handle h;
    char dbg_name[ION_MM_DBG_NAME_LEN];
    unsigned int value1;
    unsigned int value2;
    unsigned int value3;
    unsigned int value4;
};

struct ion_mm_sf_buf_info {
    union ion_legacy_handle h;
    unsigned int info[ION_MM_SF_BUF_INFO_LEN];
};

struct ion_mm_pool_info {
    size_t len;
    size_t align;
    unsigned int heap_id_mask;
    unsigned int flags;
    unsigned int ret;
};

struct ion_mm_get_iova_param {
    union ion_legacy_handle h;
    int module_id;
    unsigned int security;
    unsigned int coherent;
    unsigned int reserve_iova_start;
    unsigned int reserve_iova_end;
    unsigned long long phy_addr;
    unsigned long len;
};

struct ion_mm_data {
    enum ION_MM_CMDS mm_cmd;
    union {
        struct ion_mm_config_buffer_param config_buffer_param;
        struct ion_mm_buf_debug_info buf_debug_info_param;
        struct ion_mm_sf_buf_info sf_buf_info_param;
        struct ion_mm_pool_info pool_info_param;
        struct ion_mm_get_iova_param get_phys_param;
    };
};

/* Modern heap query (libion kernel-headers ion_4.12.h). */
#define MAX_HEAP_NAME 32
struct ion_heap_data {
    char name[MAX_HEAP_NAME];
    uint32_t type;
    uint32_t heap_id;
    uint32_t reserved0;
    uint32_t reserved1;
    uint32_t reserved2;
};

/* kdm66 drivers/misc/mediatek/camera_mem/camera_mem.h */
#define CAM_MEM_MAGIC 'I'
struct CAM_MEM_DEV_ION_NODE_STRUCT {
    int memID;
    unsigned long long dma_pa;
    char username[64];
    bool need_sec_handle;
    unsigned int sec_handle;
};
#define CAM_MEM_ION_MAP_PA _IOWR(CAM_MEM_MAGIC, 0, struct CAM_MEM_DEV_ION_NODE_STRUCT)
#define CAM_MEM_ION_UNMAP_PA _IOW(CAM_MEM_MAGIC, 1, struct CAM_MEM_DEV_ION_NODE_STRUCT)

#if defined(__aarch64__)
_Static_assert(sizeof(struct ion_mm_data) == 80, "ion_mm_data");
_Static_assert(offsetof(struct ion_mm_data, get_phys_param) == 8, "ion_mm_data union");
_Static_assert(offsetof(struct ion_mm_get_iova_param, module_id) == 8, "get_iova module_id");
_Static_assert(offsetof(struct ion_mm_get_iova_param, phy_addr) == 32, "get_iova phy_addr");
_Static_assert(offsetof(struct ion_mm_get_iova_param, len) == 40, "get_iova len");
_Static_assert(sizeof(struct ion_mm_get_iova_param) == 48, "get_iova size");
_Static_assert(offsetof(struct ion_mm_buf_debug_info, dbg_name) == 8, "dbg_name");
_Static_assert(sizeof(struct ion_mm_buf_debug_info) == 72, "dbg info size");
_Static_assert(sizeof(struct ion_sys_data) == 120, "ion_sys_data");
_Static_assert(offsetof(struct ion_sys_cache_sync_param, size) == 16, "cache_sync size");
_Static_assert(offsetof(struct ion_sys_cache_sync_param, sync_type) == 20, "cache_sync type");
_Static_assert(offsetof(struct ion_sys_get_phys_param, phy_addr) == 8, "get_phys phy_addr");
_Static_assert(offsetof(struct ion_dma_param, dma_dir) == 24, "dma_param dir");
_Static_assert(sizeof(struct ion_heap_data) == 52, "ion_heap_data");
_Static_assert(sizeof(struct CAM_MEM_DEV_ION_NODE_STRUCT) == 0x58, "cam_mem node");
_Static_assert(CAM_MEM_ION_MAP_PA == 0xc0584900, "CAM_MEM_ION_MAP_PA");
_Static_assert(CAM_MEM_ION_UNMAP_PA == 0x40584901, "CAM_MEM_ION_UNMAP_PA");
#endif

/* ------------------------------------------------------------------------- */
/* Scope: allow-listed callers. */
/* ------------------------------------------------------------------------- */

static const char* const kAllowedCallers[] = {
        "libcamdrv_imem.so",          "libdip_imem.so",       "libmtkcam_3rdparty.customer.so",
        "libmtkcam_fdvt.so",          "libSuperSensor.so",    "libmialgo_ie_capture.so",
        "libmialgo_video_enhance.so", "libmtkcam_imgbuf.so",
};

static const char* caller_base(const void* ret_addr) {
    Dl_info info;
    if (dladdr(ret_addr, &info) == 0 || info.dli_fname == NULL) return NULL;
    const char* base = strrchr(info.dli_fname, '/');
    return base ? base + 1 : info.dli_fname;
}

static bool caller_allowed(const void* ret_addr) {
    const char* base = caller_base(ret_addr);
    if (base == NULL) return false;
    for (size_t i = 0; i < sizeof(kAllowedCallers) / sizeof(kAllowedCallers[0]); i++) {
        if (strcmp(base, kAllowedCallers[i]) == 0) return true;
    }
    return false;
}

/* ------------------------------------------------------------------------- */
/* State.                                                                    */
/* ------------------------------------------------------------------------- */

/* imgbuf opens one client per user until 2048 fds (sharediondevicefd.threshold). */
#define MAX_CLIENTS 2048
#define MAX_HANDLES 4096
#define MAX_PINS 4096
#define GC_EVERY 32
#define CAM_MEM_DEV "/dev/camera-mem"
#define HEAP_CACHED "mtk_mm"
#define HEAP_UNCACHED "mtk_mm-uncached"

struct shim_client {
    int fd; /* dup() of g_cam_mem_fd, -1 = free slot */
    char name[ION_MM_DBG_NAME_LEN];
};

struct shim_handle {
    ion_user_handle_t id; /* 0 = free slot */
    int client_fd;
    int buf_fd; /* dma-buf fd owned by the shim */
    size_t size;
    int module_id;
    char dbg_name[ION_MM_DBG_NAME_LEN];
    unsigned int dbg_value[4];
    unsigned int sf_info[ION_MM_SF_BUF_INFO_LEN];
};

/* One camera-mem mapping per dma-buf; buf_fd is the memID the kernel knows it by. */
struct shim_pin {
    int buf_fd; /* -1 = free slot */
    dev_t dev;
    ino_t ino;
    unsigned long long iova;
};

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static int g_cam_mem_fd = -1;
static BufferAllocator* g_allocator;
static struct shim_client g_clients[MAX_CLIENTS];
static struct shim_handle g_handles[MAX_HANDLES];
static struct shim_pin g_pins[MAX_PINS];
static int g_pin_count;
static unsigned int g_gc_tick;
static ion_user_handle_t g_next_id = 1;
static bool g_inited;

static void init_locked(void) {
    if (g_inited) return;
    for (int i = 0; i < MAX_CLIENTS; i++) g_clients[i].fd = -1;
    for (int i = 0; i < MAX_PINS; i++) g_pins[i].buf_fd = -1;
    g_inited = true;
}

static struct shim_client* find_client_locked(int fd) {
    if (fd < 0 || !g_inited) return NULL;
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (g_clients[i].fd == fd) return &g_clients[i];
    }
    return NULL;
}

static bool is_client(int fd) {
    pthread_mutex_lock(&g_lock);
    bool r = find_client_locked(fd) != NULL;
    pthread_mutex_unlock(&g_lock);
    return r;
}

static struct shim_handle* find_handle_locked(int client_fd, ion_user_handle_t id) {
    if (id <= 0) return NULL;
    for (int i = 0; i < MAX_HANDLES; i++) {
        if (g_handles[i].id == id && g_handles[i].client_fd == client_fd) return &g_handles[i];
    }
    return NULL;
}

static ion_user_handle_t add_handle_locked(int client_fd, int buf_fd) {
    for (int i = 0; i < MAX_HANDLES; i++) {
        if (g_handles[i].id != 0) continue;
        struct shim_handle* h = &g_handles[i];
        memset(h, 0, sizeof(*h));
        h->id = g_next_id++;
        if (g_next_id <= 0) g_next_id = 1;
        h->client_fd = client_fd;
        h->buf_fd = buf_fd;
        off_t end = lseek(buf_fd, 0, SEEK_END);
        h->size = end > 0 ? (size_t)end : 0;
        lseek(buf_fd, 0, SEEK_SET);
        return h->id;
    }
    return -ENOMEM;
}

static void pin_unmap_locked(struct shim_pin* p) {
    struct CAM_MEM_DEV_ION_NODE_STRUCT node;
    memset(&node, 0, sizeof(node));
    node.memID = p->buf_fd;
    node.dma_pa = p->iova;
    strncpy(node.username, LOG_TAG, sizeof(node.username) - 1);
    if (ioctl(g_cam_mem_fd, CAM_MEM_ION_UNMAP_PA, &node) < 0)
        ALOGE("CAM_MEM_ION_UNMAP_PA fd %d failed: %d", p->buf_fd, -errno);
    close(p->buf_fd);
    p->buf_fd = -1;
    g_pin_count--;
}

/* Unmap every pinned dma-buf that no other fd in this process refers to. */
static void gc_pins_locked(void) {
    if (g_pin_count == 0) return;
    static bool seen[MAX_PINS];
    memset(seen, 0, sizeof(seen));
    DIR* d = opendir("/proc/self/fd");
    if (d == NULL) return;
    int dfd = dirfd(d);
    struct dirent* e;
    while ((e = readdir(d)) != NULL) {
        if (e->d_name[0] < '0' || e->d_name[0] > '9') continue;
        int fd = atoi(e->d_name);
        if (fd == dfd) continue;
        struct stat st;
        if (fstat(fd, &st) < 0) continue;
        for (int i = 0; i < MAX_PINS; i++) {
            struct shim_pin* p = &g_pins[i];
            if (p->buf_fd < 0 || p->buf_fd == fd) continue;
            if (p->ino == st.st_ino && p->dev == st.st_dev) seen[i] = true;
        }
    }
    closedir(d);
    for (int i = 0; i < MAX_PINS; i++) {
        if (g_pins[i].buf_fd >= 0 && !seen[i]) pin_unmap_locked(&g_pins[i]);
    }
}

static void unmap_all_pins_locked(void) {
    for (int i = 0; i < MAX_PINS; i++) {
        if (g_pins[i].buf_fd >= 0) pin_unmap_locked(&g_pins[i]);
    }
}

static void drop_handle_locked(struct shim_handle* h) {
    if (h->buf_fd >= 0) close(h->buf_fd);
    memset(h, 0, sizeof(*h));
    h->buf_fd = -1;
}

/* fd -> IOVA through /dev/camera-mem (same window as ISP/DIP/FDVT). */
static int cam_mem_map_locked(struct shim_handle* h, unsigned long long* iova) {
    struct stat st;
    if (fstat(h->buf_fd, &st) < 0) return -errno;
    for (int i = 0; i < MAX_PINS; i++) {
        struct shim_pin* p = &g_pins[i];
        if (p->buf_fd >= 0 && p->ino == st.st_ino && p->dev == st.st_dev) {
            *iova = p->iova;
            return 0;
        }
    }
    if (g_pin_count >= MAX_PINS) gc_pins_locked();
    struct shim_pin* p = NULL;
    for (int i = 0; i < MAX_PINS && p == NULL; i++) {
        if (g_pins[i].buf_fd < 0) p = &g_pins[i];
    }
    if (p == NULL) {
        ALOGE("too many mapped buffers");
        return -ENOMEM;
    }
    int pfd = fcntl(h->buf_fd, F_DUPFD_CLOEXEC, 0);
    if (pfd < 0) return -errno;
    struct CAM_MEM_DEV_ION_NODE_STRUCT node;
    memset(&node, 0, sizeof(node));
    node.memID = pfd;
    strncpy(node.username, h->dbg_name[0] ? h->dbg_name : LOG_TAG, sizeof(node.username) - 1);
    if (ioctl(g_cam_mem_fd, CAM_MEM_ION_MAP_PA, &node) < 0) {
        int err = -errno;
        ALOGE("CAM_MEM_ION_MAP_PA fd %d failed: %d", pfd, err);
        close(pfd);
        return err;
    }
    p->buf_fd = pfd;
    p->dev = st.st_dev;
    p->ino = st.st_ino;
    p->iova = node.dma_pa;
    g_pin_count++;
    *iova = p->iova;
    return 0;
}

static int sync_buf(int buf_fd, SyncType type) {
    int ret = DmabufHeapCpuSyncStart2(g_allocator, (unsigned int)buf_fd, type);
    if (ret < 0) return ret;
    return DmabufHeapCpuSyncEnd2(g_allocator, (unsigned int)buf_fd, type);
}

static int open_client(const char* name) {
    pthread_mutex_lock(&g_lock);
    init_locked();
    int ret = -1;
    if (g_cam_mem_fd < 0) {
        g_cam_mem_fd = open(CAM_MEM_DEV, O_RDWR | O_CLOEXEC);
        if (g_cam_mem_fd < 0) {
            ALOGE("open %s failed: %s", CAM_MEM_DEV, strerror(errno));
            goto out;
        }
    }
    if (g_allocator == NULL) {
        g_allocator = CreateDmabufHeapBufferAllocator();
        if (g_allocator == NULL) {
            ALOGE("CreateDmabufHeapBufferAllocator failed");
            goto out;
        }
    }
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (g_clients[i].fd >= 0) continue;
        int fd = fcntl(g_cam_mem_fd, F_DUPFD_CLOEXEC, 0);
        if (fd < 0) {
            ALOGE("dup camera-mem fd failed: %s", strerror(errno));
            goto out;
        }
        g_clients[i].fd = fd;
        memset(g_clients[i].name, 0, sizeof(g_clients[i].name));
        if (name) strncpy(g_clients[i].name, name, sizeof(g_clients[i].name) - 1);
        ret = fd;
        goto out;
    }
    ALOGE("too many ion clients");
out:
    pthread_mutex_unlock(&g_lock);
    return ret;
}

static int close_client(int fd) {
    pthread_mutex_lock(&g_lock);
    struct shim_client* c = find_client_locked(fd);
    if (c == NULL) {
        pthread_mutex_unlock(&g_lock);
        return -1; /* stub result for non-shim fds */
    }
    for (int i = 0; i < MAX_HANDLES; i++) {
        if (g_handles[i].id != 0 && g_handles[i].client_fd == fd) drop_handle_locked(&g_handles[i]);
    }
    c->fd = -1;
    int ret = close(fd) < 0 ? -errno : 0;
    bool any = false;
    for (int i = 0; i < MAX_CLIENTS && !any; i++) any = g_clients[i].fd >= 0;
    if (!any) unmap_all_pins_locked();
    pthread_mutex_unlock(&g_lock);
    return ret;
}

static int alloc_buf(size_t len, unsigned int heap_mask, unsigned int flags) {
    if (len == 0) return -EINVAL;
    if ((heap_mask & ION_HEAP_NONSECURE_MASK) == 0) {
        /* Secure heaps (ION_HEAP_SECURE_MASK) are not supported; other masks are unknown. */
        ALOGE("heap mask 0x%x not supported (%s)", heap_mask,
              (heap_mask & ION_HEAP_SECURE_MASK) ? "secure heaps are not supported" : "unknown heap");
        return -EINVAL;
    }
    const char* heap = (flags & ION_FLAG_CACHED) ? HEAP_CACHED : HEAP_UNCACHED;
    int fd = DmabufHeapAlloc2(g_allocator, heap, len, 0);
    if (fd < 0) ALOGE("DmabufHeapAlloc2(%s, %zu) failed: %d", heap, len, fd);
    return fd;
}

/* ------------------------------------------------------------------------- */
/* AOSP libion API.                                                          */
/* ------------------------------------------------------------------------- */

EXPORT int ion_open(void) {
    if (!caller_allowed(__builtin_return_address(0))) return -1;
    return open_client(NULL);
}

EXPORT int ion_close(int fd) {
    return close_client(fd);
}

/*
 * libdip_imem opens /dev/ion with a raw open() in DipIMemDrvImp::init and passes that fd here.
 * GKI has no /dev/ion, so the fd is -1, and a 0 answer sends allocVirtBuf down the modular
 * path (ion_query_heap_cnt on the dead fd). Answer 1 for it so it takes mt_ion_open and the
 * legacy ion_alloc/ion_share/ion_mmap calls this shim serves. libcamdrv_imem keeps its own
 * DmaBuf path and must still see 0.
 */
EXPORT int ion_is_legacy(int fd) {
    if (is_client(fd)) return 1;
    if (fd < 0) {
        const char* base = caller_base(__builtin_return_address(0));
        if (base != NULL && strcmp(base, "libdip_imem.so") == 0) return 1;
    }
    return 0;
}

/* Replaces BufferAllocator::CheckIonSupport() in libmtkcam_imgbuf.so only. */
EXPORT bool camshim_imgbuf_check_ion_support_always(void) {
    return true;
}

EXPORT int ion_is_using_modular_heaps(int fd) {
    (void)fd;
    return 0;
}

EXPORT int ion_alloc(int fd, size_t len, size_t align, unsigned int heap_mask, unsigned int flags,
                     ion_user_handle_t* handle) {
    (void)align; /* dma-heap buffers are page aligned */
    if (!is_client(fd)) return -1;
    if (handle == NULL) return -EINVAL;
    pthread_mutex_lock(&g_lock);
    int buf = alloc_buf(len, heap_mask, flags);
    int ret = buf;
    if (buf >= 0) {
        ret = add_handle_locked(fd, buf);
        if (ret < 0) {
            close(buf);
        } else {
            *handle = ret;
            ret = 0;
        }
    }
    pthread_mutex_unlock(&g_lock);
    return ret;
}

EXPORT int ion_alloc_fd(int fd, size_t len, size_t align, unsigned int heap_mask, unsigned int flags,
                        int* handle_fd) {
    (void)align;
    if (!is_client(fd)) return -1;
    if (handle_fd == NULL) return -EINVAL;
    pthread_mutex_lock(&g_lock);
    int buf = alloc_buf(len, heap_mask, flags);
    pthread_mutex_unlock(&g_lock);
    if (buf < 0) return buf;
    *handle_fd = buf;
    return 0;
}

EXPORT int ion_sync_fd(int fd, int handle_fd) {
    if (!is_client(fd)) return -1;
    return sync_buf(handle_fd, kSyncReadWrite);
}

EXPORT int ion_free(int fd, ion_user_handle_t handle) {
    if (!is_client(fd)) return -1;
    pthread_mutex_lock(&g_lock);
    struct shim_handle* h = find_handle_locked(fd, handle);
    int ret = -EINVAL;
    if (h != NULL) {
        drop_handle_locked(h);
        ret = 0;
        if (++g_gc_tick % GC_EVERY == 0) gc_pins_locked();
    }
    pthread_mutex_unlock(&g_lock);
    return ret;
}

static int dup_handle_fd(int fd, ion_user_handle_t handle) {
    pthread_mutex_lock(&g_lock);
    struct shim_handle* h = find_handle_locked(fd, handle);
    int ret = -EINVAL;
    if (h != NULL) {
        ret = fcntl(h->buf_fd, F_DUPFD_CLOEXEC, 0);
        if (ret < 0) ret = -errno;
    }
    pthread_mutex_unlock(&g_lock);
    return ret;
}

EXPORT int ion_map(int fd, ion_user_handle_t handle, size_t length, int prot, int flags, off_t offset,
                   unsigned char** ptr, int* map_fd) {
    if (!is_client(fd)) return -1;
    if (ptr == NULL || map_fd == NULL) return -EINVAL;
    int mfd = dup_handle_fd(fd, handle);
    if (mfd < 0) return mfd;
    void* p = mmap(NULL, length, prot, flags, mfd, offset);
    if (p == MAP_FAILED) {
        int err = -errno;
        close(mfd);
        return err;
    }
    *ptr = p;
    *map_fd = mfd;
    return 0;
}

EXPORT int ion_share(int fd, ion_user_handle_t handle, int* share_fd) {
    if (!is_client(fd)) return -1;
    if (share_fd == NULL) return -EINVAL;
    int sfd = dup_handle_fd(fd, handle);
    if (sfd < 0) return sfd;
    *share_fd = sfd;
    return 0;
}

EXPORT int ion_import(int fd, int share_fd, ion_user_handle_t* handle) {
    if (!is_client(fd)) return -1;
    if (handle == NULL || share_fd < 0) return -EINVAL;
    int buf = fcntl(share_fd, F_DUPFD_CLOEXEC, 0);
    if (buf < 0) return -errno;
    pthread_mutex_lock(&g_lock);
    int ret = add_handle_locked(fd, buf);
    pthread_mutex_unlock(&g_lock);
    if (ret < 0) {
        close(buf);
        return ret;
    }
    *handle = ret;
    return 0;
}

EXPORT int ion_query_heap_cnt(int fd, int* cnt) {
    if (!is_client(fd)) return -1;
    if (cnt == NULL) return -EINVAL;
    *cnt = 1;
    return 0;
}

EXPORT int ion_query_get_heaps(int fd, int cnt, void* buffers) {
    if (!is_client(fd)) return -1;
    if (buffers == NULL || cnt < 1) return -EINVAL;
    struct ion_heap_data* d = (struct ion_heap_data*)buffers;
    memset(d, 0, sizeof(*d));
    /* The only heap name the C-class blobs look up (string in libcamdrv_imem/libdip_imem). */
    strncpy(d->name, "mtk_ion_mm_heap", sizeof(d->name) - 1);
    d->type = ION_HEAP_TYPE_MULTIMEDIA;
    d->heap_id = ION_HEAP_TYPE_MULTIMEDIA;
    return 0;
}

/* ------------------------------------------------------------------------- */
/* MTK libion_mtk API.                                                       */
/* ------------------------------------------------------------------------- */

EXPORT int mt_ion_open(const char* name) {
    if (!caller_allowed(__builtin_return_address(0))) return -1;
    return open_client(name);
}

EXPORT int mt_ion_close(int fd) {
    return close_client(fd);
}

EXPORT int ion_set_client_name(int fd, const char* name) {
    pthread_mutex_lock(&g_lock);
    struct shim_client* c = find_client_locked(fd);
    int ret = -1;
    if (c != NULL) {
        memset(c->name, 0, sizeof(c->name));
        if (name) strncpy(c->name, name, sizeof(c->name) - 1);
        ret = 0;
    }
    pthread_mutex_unlock(&g_lock);
    return ret;
}

EXPORT int ion_alloc_mm(int fd, size_t len, size_t align, unsigned int flags, ion_user_handle_t* handle) {
    return ion_alloc(fd, len, align, ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA), flags, handle);
}

EXPORT int ion_alloc_camera(int fd, size_t len, size_t align, unsigned int flags,
                            ion_user_handle_t* handle) {
    return ion_alloc(fd, len, align, ION_HEAP_MASK(ION_HEAP_TYPE_MULTIMEDIA_FOR_CAMERA), flags, handle);
}

EXPORT int ion_alloc_syscontig(int fd, size_t len, size_t align, unsigned int flags,
                               ion_user_handle_t* handle) {
    return ion_alloc(fd, len, align, ION_HEAP_MASK(ION_HEAP_TYPE_SYSTEM_CONTIG), flags, handle);
}

EXPORT int ion_alloc_camera_pool(int fd, size_t len, size_t align, unsigned int flags, unsigned int* ret,
                                 int cache_pool_cmd) {
    (void)len;
    (void)align;
    (void)flags;
    (void)ret;
    (void)cache_pool_cmd;
    if (!is_client(fd)) return -1;
    /* No camera cache pool on dma-heaps: not supported. */
    return -EINVAL;
}

EXPORT void* ion_mmap(int fd, void* addr, size_t length, int prot, int flags, int share_fd, off_t offset) {
    if (!is_client(fd)) return MAP_FAILED;
    return mmap(addr, length, prot, flags, share_fd, offset);
}

EXPORT int ion_munmap(int fd, void* addr, size_t length) {
    if (!is_client(fd)) return -1;
    return munmap(addr, length);
}

EXPORT int ion_share_close(int fd, int share_fd) {
    if (!is_client(fd)) return -1;
    return close(share_fd) < 0 ? -errno : 0;
}

/* Stock 4.14 libion_mtk already returns these "not support api" codes. */
EXPORT int ion_cache_sync_flush_all(int fd) {
    (void)fd;
    return -111;
}

EXPORT int ion_cache_sync_flush_range(int fd) {
    (void)fd;
    return -112;
}

EXPORT int ion_cache_sync_flush_range_va(int fd, void* addr, size_t length) {
    (void)fd;
    (void)addr;
    (void)length;
    return -113;
}

EXPORT int ion_dma_map_area(int fd, ion_user_handle_t handle, int dir) {
    (void)fd;
    (void)handle;
    (void)dir;
    return -114;
}

EXPORT int ion_dma_unmap_area(int fd, ion_user_handle_t handle, int dir) {
    (void)fd;
    (void)handle;
    (void)dir;
    return -115;
}

EXPORT int ion_dma_map_area_va(int fd, void* addr, size_t length, int dir) {
    (void)fd;
    (void)addr;
    (void)length;
    (void)dir;
    return -116;
}

EXPORT int ion_dma_unmap_area_va(int fd, void* addr, size_t length, int dir) {
    (void)fd;
    (void)addr;
    (void)length;
    (void)dir;
    return -117;
}

static int handle_fd_locked(int fd, int id, struct shim_handle** out) {
    *out = find_handle_locked(fd, id);
    return *out ? 0 : -EINVAL;
}

static int mm_cmd(int fd, struct ion_mm_data* d) {
    struct shim_handle* h = NULL;
    int ret;
    pthread_mutex_lock(&g_lock);
    switch (d->mm_cmd) {
        case ION_MM_CONFIG_BUFFER:
        case ION_MM_CONFIG_BUFFER_EXT:
            /* No per-port config here; keep module_id for the log only. */
            ret = handle_fd_locked(fd, d->config_buffer_param.h.handle, &h);
            if (ret == 0) h->module_id = d->config_buffer_param.module_id;
            break;
        case ION_MM_SET_DEBUG_INFO:
            ret = handle_fd_locked(fd, d->buf_debug_info_param.h.handle, &h);
            if (ret == 0) {
                memcpy(h->dbg_name, d->buf_debug_info_param.dbg_name, ION_MM_DBG_NAME_LEN);
                h->dbg_name[ION_MM_DBG_NAME_LEN - 1] = '\0';
                h->dbg_value[0] = d->buf_debug_info_param.value1;
                h->dbg_value[1] = d->buf_debug_info_param.value2;
                h->dbg_value[2] = d->buf_debug_info_param.value3;
                h->dbg_value[3] = d->buf_debug_info_param.value4;
                DmabufSetName(g_allocator, (unsigned int)h->buf_fd, h->dbg_name);
            }
            break;
        case ION_MM_GET_DEBUG_INFO:
            ret = handle_fd_locked(fd, d->buf_debug_info_param.h.handle, &h);
            if (ret == 0) {
                memcpy(d->buf_debug_info_param.dbg_name, h->dbg_name, ION_MM_DBG_NAME_LEN);
                d->buf_debug_info_param.value1 = h->dbg_value[0];
                d->buf_debug_info_param.value2 = h->dbg_value[1];
                d->buf_debug_info_param.value3 = h->dbg_value[2];
                d->buf_debug_info_param.value4 = h->dbg_value[3];
            }
            break;
        case ION_MM_SET_SF_BUF_INFO:
            ret = handle_fd_locked(fd, d->sf_buf_info_param.h.handle, &h);
            if (ret == 0) memcpy(h->sf_info, d->sf_buf_info_param.info, sizeof(h->sf_info));
            break;
        case ION_MM_GET_SF_BUF_INFO:
            ret = handle_fd_locked(fd, d->sf_buf_info_param.h.handle, &h);
            if (ret == 0) memcpy(d->sf_buf_info_param.info, h->sf_info, sizeof(h->sf_info));
            break;
        case ION_MM_GET_IOVA:
        case ION_MM_GET_IOVA_EXT:
            ret = handle_fd_locked(fd, d->get_phys_param.h.handle, &h);
            if (ret == 0) {
                unsigned long long iova = 0;
                /* Legacy module_id (M4U port) has no meaning here. */
                ret = cam_mem_map_locked(h, &iova);
                if (ret == 0) {
                    d->get_phys_param.phy_addr = iova;
                    d->get_phys_param.len = h->size;
                }
            }
            break;
        default:
            /* ACQ/QRY_CACHE_POOL: no dma-heap counterpart, not supported. */
            ALOGE("ION_CMD_MULTIMEDIA cmd %d not supported", d->mm_cmd);
            ret = -EINVAL;
            break;
    }
    pthread_mutex_unlock(&g_lock);
    return ret;
}

static SyncType cache_sync_type(enum ION_CACHE_SYNC_TYPE t) {
    switch (t) {
        case ION_CACHE_CLEAN_BY_RANGE:
        case ION_CACHE_CLEAN_BY_RANGE_USE_PA:
        case ION_CACHE_CLEAN_ALL:
            return kSyncWrite;
        case ION_CACHE_INVALID_BY_RANGE:
        case ION_CACHE_INVALID_BY_RANGE_USE_PA:
        case ION_CACHE_INVALID_ALL:
            return kSyncRead;
        default:
            return kSyncReadWrite;
    }
}

static SyncType dma_dir_type(enum ION_DMA_DIR dir) {
    switch (dir) {
        case ION_DMA_TO_DEVICE:
            return kSyncWrite;
        case ION_DMA_FROM_DEVICE:
            return kSyncRead;
        default:
            return kSyncReadWrite;
    }
}

static int sys_cmd(int fd, struct ion_sys_data* d) {
    struct shim_handle* h = NULL;
    int ret;
    int buf_fd = -1;
    SyncType type = kSyncReadWrite;
    pthread_mutex_lock(&g_lock);
    switch (d->sys_cmd) {
        case ION_SYS_CACHE_SYNC:
            /* dma-buf sync is whole-buffer; va/size are not honoured. */
            ret = handle_fd_locked(fd, d->cache_sync_param.h.handle, &h);
            if (ret == 0) {
                buf_fd = h->buf_fd;
                type = cache_sync_type(d->cache_sync_param.sync_type);
            }
            break;
        case ION_SYS_DMA_OP:
            if (d->dma_param.dma_type == ION_DMA_CACHE_FLUSH_ALL) {
                ret = -EINVAL;
                break;
            }
            ret = handle_fd_locked(fd, d->dma_param.h.handle, &h);
            if (ret == 0) {
                buf_fd = h->buf_fd;
                type = (d->dma_param.dma_type == ION_DMA_FLUSH_BY_RANGE ||
                        d->dma_param.dma_type == ION_DMA_FLUSH_BY_RANGE_USE_VA)
                               ? kSyncReadWrite
                               : dma_dir_type(d->dma_param.dma_dir);
            }
            break;
        case ION_SYS_GET_PHYS:
            ret = handle_fd_locked(fd, d->get_phys_param.h.handle, &h);
            if (ret == 0) {
                unsigned long long iova = 0;
                ret = cam_mem_map_locked(h, &iova);
                if (ret == 0) {
                    d->get_phys_param.phy_addr = (unsigned long)iova;
                    d->get_phys_param.len = h->size;
                }
            }
            break;
        case ION_SYS_GET_CLIENT:
            d->get_client_param.client = (unsigned int)fd;
            ret = 0;
            break;
        case ION_SYS_SET_HANDLE_BACKTRACE:
            /* Debug-only record, no dma-heap counterpart. */
            ret = 0;
            break;
        case ION_SYS_SET_CLIENT_NAME: {
            struct shim_client* c = find_client_locked(fd);
            if (c != NULL) {
                memcpy(c->name, d->client_name_param.name, sizeof(c->name));
                c->name[sizeof(c->name) - 1] = '\0';
            }
            ret = 0;
            break;
        }
        default:
            ret = -EINVAL;
            break;
    }
    /* Sync under the lock so a concurrent ion_free cannot close buf_fd. */
    if (ret == 0 && buf_fd >= 0) ret = sync_buf(buf_fd, type);
    pthread_mutex_unlock(&g_lock);
    return ret;
}

EXPORT int ion_custom_ioctl(int fd, unsigned int cmd, void* arg) {
    if (!is_client(fd)) return -1;
    if (arg == NULL) return -EINVAL;
    switch (cmd) {
        case ION_CMD_MULTIMEDIA:
            return mm_cmd(fd, (struct ion_mm_data*)arg);
        case ION_CMD_SYSTEM:
            return sys_cmd(fd, (struct ion_sys_data*)arg);
        default:
            /* ION_CMD_MULTIMEDIA_SEC: secure camera is not supported. */
            ALOGE("ion_custom_ioctl cmd %u not supported", cmd);
            return -EINVAL;
    }
}
