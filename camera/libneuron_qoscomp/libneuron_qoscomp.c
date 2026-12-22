/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

/*
 * The MediaTek camera algorithms were built against NeuroPilot 4, whose
 * QoSOptions ends with the profiled data pointer at 0x10. The neuron runtime
 * that matches the APU middleware on this kernel takes the NeuroPilot 5
 * layout, which grew three boost and power fields and moved the pointer to
 * 0x20, so it reads past the caller's struct. Convert the options before
 * handing them on. Every other NeuronRuntime symbol resolves through the
 * runtime this library depends on.
 */

#include <dlfcn.h>
#include <pthread.h>
#include <stddef.h>
#include <stdint.h>

#include <log/log.h>

#define LOG_TAG_QOS "neuron_qoscomp"
#define EXPORT __attribute__((visibility("default")))

struct QoSOptionsV4 {
    int32_t preference;
    int32_t priority;
    uint8_t boostValue;
    uint16_t deadline;
    uint16_t abortTime;
    void* profiledQoSData;
};

struct QoSOptionsV5 {
    int32_t preference;
    int32_t priority;
    uint8_t boostValue;
    uint8_t maxBoostValue;
    uint8_t minBoostValue;
    uint16_t deadline;
    uint16_t abortTime;
    int32_t delayedPowerOffTime;
    int32_t powerPolicy;
    int32_t applicationType;
    void* profiledQoSData;
};

_Static_assert(offsetof(struct QoSOptionsV4, deadline) == 0xa, "v4 deadline");
_Static_assert(offsetof(struct QoSOptionsV4, abortTime) == 0xc, "v4 abortTime");
_Static_assert(offsetof(struct QoSOptionsV4, profiledQoSData) == 0x10, "v4 profiled");
_Static_assert(offsetof(struct QoSOptionsV5, deadline) == 0xc, "v5 deadline");
_Static_assert(offsetof(struct QoSOptionsV5, delayedPowerOffTime) == 0x10, "v5 power off");
_Static_assert(offsetof(struct QoSOptionsV5, applicationType) == 0x18, "v5 app type");
_Static_assert(offsetof(struct QoSOptionsV5, profiledQoSData) == 0x20, "v5 profiled");

#define BOOST_MAX 100
#define BOOST_MIN 0
#define POWER_OFF_TIME_DEFAULT (-1)
#define POWER_POLICY_DEFAULT 0
#define APP_NORMAL 0

typedef int (*SetQoSOptionFn)(void*, const struct QoSOptionsV5*);

static pthread_once_t g_once = PTHREAD_ONCE_INIT;
static SetQoSOptionFn g_set_qos;

static void resolve_real(void) {
    void* handle = dlopen("libneuron_runtime.so", RTLD_NOW | RTLD_NOLOAD);
    if (!handle) handle = dlopen("libneuron_runtime.so", RTLD_NOW);
    if (!handle) {
        __android_log_print(ANDROID_LOG_ERROR, LOG_TAG_QOS, "dlopen runtime: %s", dlerror());
        return;
    }
    g_set_qos = (SetQoSOptionFn)dlsym(handle, "NeuronRuntime_setQoSOption");
    if (!g_set_qos)
        __android_log_print(ANDROID_LOG_ERROR, LOG_TAG_QOS, "dlsym setQoSOption: %s", dlerror());
}

EXPORT int NeuronRuntime_setQoSOption(void* runtime, const struct QoSOptionsV4* in) {
    struct QoSOptionsV5 out;

    pthread_once(&g_once, resolve_real);
    if (!g_set_qos) return 4; /* NEURONRUNTIME_BAD_STATE */
    if (!in) return g_set_qos(runtime, NULL);

    out.preference = in->preference;
    out.priority = in->priority;
    out.boostValue = in->boostValue;
    out.maxBoostValue = BOOST_MAX;
    out.minBoostValue = BOOST_MIN;
    out.deadline = in->deadline;
    out.abortTime = in->abortTime;
    out.delayedPowerOffTime = POWER_OFF_TIME_DEFAULT;
    out.powerPolicy = POWER_POLICY_DEFAULT;
    out.applicationType = APP_NORMAL;
    out.profiledQoSData = in->profiledQoSData;
    return g_set_qos(runtime, &out);
}
