/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

/*
 * The stock neuron runtime takes the NeuroPilot 4 QoSOptions layout the camera
 * algorithms pass, so hand them on unchanged.
 * Callers dlsym the other NeuronRuntime symbols through this library, so it keeps the
 * runtime as a dependency.
 */

#include <dlfcn.h>
#include <pthread.h>

#include <log/log.h>

#define LOG_TAG_QOS "neuron_qoscomp"
#define EXPORT __attribute__((visibility("default")))

typedef int (*SetQoSOptionFn)(void*, const void*);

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

EXPORT int NeuronRuntime_setQoSOption(void* runtime, const void* in) {
    pthread_once(&g_once, resolve_real);
    if (!g_set_qos) return 4; /* NEURONRUNTIME_BAD_STATE */
    return g_set_qos(runtime, in);
}
