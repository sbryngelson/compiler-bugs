// A value stored to a thread array in the last pass of a loop is not seen by the read right after the loop.
//
// build: clang++ -std=c++17 -O2 -fobjc-arc -framework Metal -framework Foundation stale_read.mm -o stale_read
// run:   ./stale_read            (about 3 seconds; exit status 1 if any number is wrong)
//
// Each thread sets a[0..3] to -1, writes 16 numbers of its own to a buffer (this keeps the memory path busy), stores v to a[0], a[1], a[2]
// in a loop, and writes a[2] to the output. The output must be v. On an M5 Pro between a quarter and a third of all threads write -1.
// The function "far" is never called (P[2] is 0), but we have seen the fault only in kernels that contain a real call; it is recursive so
// that the call cannot be inlined (Metal Shading Language Specification 1.5.4). Every thread writes only elements of its own, all in bounds.
#import <Metal/Metal.h>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
static const char* KERNEL = R"(
#include <metal_stdlib>
using namespace metal;
int far(thread int* a, int n) { a[2] = 1; return n < 1 ? 1 : n * far(a, n - 1) + 1; }
kernel void k(device int* out [[buffer(0)]], constant int* P [[buffer(1)]], device uint* x [[buffer(2)]], uint t [[thread_position_in_grid]]) {
    int a[4] = {-1, -1, -1, -1};
    for (uint i = 0; i < STORES; ++i) x[t * 16 + i * 65536] = t; // t < 4096, i < 16: below 2^20
    for (int c = 0; c < P[0]; ++c) a[c] = P[1];                  // P[0] is 3
    BETWEEN
    int e = 0;
    if (P[2]) e = far(a, P[2]);                                  // P[2] is 0
    out[t] = a[2] + e;
}
)";
static void quit(const char* why, NSError* e) { std::printf("%s: %s\n", why, e.localizedDescription.UTF8String); std::exit(2); }
static double now() { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static long run(id<MTLDevice> dev, const char* title, const char* stores, const char* between) {
    const int THREADS = 4096; NSError* e = nil; const std::string text = std::string("#define STORES ") + stores + "\n#define BETWEEN " + between + "\n" + KERNEL;
    id<MTLLibrary> lib = [dev newLibraryWithSource:@(text.c_str()) options:[MTLCompileOptions new] error:&e]; if (!lib) quit("does not compile", e);
    id<MTLComputePipelineState> p = [dev newComputePipelineStateWithFunction:[lib newFunctionWithName:@"k"] error:&e]; if (!p || p.maxTotalThreadsPerThreadgroup < 128) quit("no pipeline", e);
    id<MTLCommandQueue> q = [dev newCommandQueue]; id<MTLBuffer> out = [dev newBufferWithLength:THREADS * 4 options:MTLResourceStorageModeShared], x = [dev newBufferWithLength:(1 << 20) * 4 options:MTLResourceStorageModePrivate]; if (!out || !x) quit("no memory", nil);
    int* g = (int*)out.contents; long launches = 0, wrong = 0, numbers = 0, before = 0; int v = 100;
    for (const double t0 = now(); now() - t0 < 1; ++launches, v = v == 100000 ? 100 : v + 1) @autoreleasepool {
        std::memset(g, 0, THREADS * 4); const int P[3] = {3, v, 0};
        id<MTLCommandBuffer> b = [q commandBuffer]; id<MTLComputeCommandEncoder> w = [b computeCommandEncoder]; [w setComputePipelineState:p]; [w setBuffer:out offset:0 atIndex:0]; [w setBytes:P length:sizeof P atIndex:1]; [w setBuffer:x offset:0 atIndex:2];
        [w dispatchThreads:MTLSizeMake(THREADS, 1, 1) threadsPerThreadgroup:MTLSizeMake(128, 1, 1)]; [w endEncoding]; [b commit]; [b waitUntilCompleted]; if (b.status != MTLCommandBufferStatusCompleted) quit("a command buffer failed", b.error);
        long bad = 0; for (int t = 0; t < THREADS; ++t) if (g[t] != v) { if (numbers + bad == 0) std::printf("    first: launch %ld, thread %d: %d, must be %d\n", launches, t, g[t], v); ++bad; before += g[t] == -1; }
        wrong += bad > 0; numbers += bad;
    }
    std::printf("%s: %ld of %ld launches wrong; %.1f%% of all threads, %ld wrong numbers, %ld of them -1\n", title, wrong, launches, 100. * numbers / THREADS / launches, numbers, before);
    return wrong;
}
int main() {
    id<MTLDevice> dev = MTLCreateSystemDefaultDevice(); std::printf("%s, macOS %s\n", dev.name.UTF8String, NSProcessInfo.processInfo.operatingSystemVersionString.UTF8String);
    long wrong = run(dev, "1. the kernel", "16", "");
    wrong += run(dev, "2. a threadgroup_barrier between the loop and the read", "16", "threadgroup_barrier(mem_flags::mem_none);");
    wrong += run(dev, "3. without the 16 stores to the buffer", "0", "");
    return wrong != 0;
}
