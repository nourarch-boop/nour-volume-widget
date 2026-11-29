/*
 * soundbars-audio: Lightweight PipeWire/PulseAudio FFT spectrum daemon
 * with built-in localhost RFC-6455 WebSocket server for the Sound Bars
 * KDE Plasma 6 desktop widget.
 *
 * Captures system output audio via @DEFAULT_MONITOR@ (libpulse-simple),
 * computes a 64-band perceptually weighted FFT spectrum (FFTW3f), and
 * streams normalized bars at 60 FPS over ws://127.0.0.1:47891.
 */

#define _GNU_SOURCE
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <fftw3.h>
#include <math.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <pthread.h>
#include <pulse/error.h>
#include <pulse/simple.h>
#include <signal.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define WS_PORT            47891
#define MAX_CLIENTS        16
#define SAMPLE_RATE        44100
#define READ_CHUNK         512
#define FFT_SIZE           2048
#define NUM_BANDS          64
#define FRAME_MS           16
#define IDLE_EXIT_SECONDS  20

/* ------------------------------------------------------------------------- */
/* Minimal SHA-1 & Base64 for RFC-6455 WebSocket handshake                   */
/* ------------------------------------------------------------------------- */

typedef struct {
    uint32_t state[5];
    uint64_t count;
    uint8_t buffer[64];
} sha1_ctx;

static inline uint32_t rol32(uint32_t v, int bits) {
    return (v << bits) | (v >> (32 - bits));
}

static void sha1_transform(uint32_t state[5], const uint8_t block[64]) {
    uint32_t w[80];
    for (int i = 0; i < 16; i++) {
        w[i] = ((uint32_t)block[i * 4] << 24) |
               ((uint32_t)block[i * 4 + 1] << 16) |
               ((uint32_t)block[i * 4 + 2] << 8) |
               ((uint32_t)block[i * 4 + 3]);
    }
    for (int i = 16; i < 80; i++) {
        w[i] = rol32(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    }

    uint32_t a = state[0], b = state[1], c = state[2], d = state[3], e = state[4];
    for (int i = 0; i < 80; i++) {
        uint32_t f, k;
        if (i < 20) {
            f = (b & c) | ((~b) & d);
            k = 0x5A827999u;
        } else if (i < 40) {
            f = b ^ c ^ d;
            k = 0x6ED9EBA1u;
        } else if (i < 60) {
            f = (b & c) | (b & d) | (c & d);
            k = 0x8F1BBCDCu;
        } else {
            f = b ^ c ^ d;
            k = 0xCA62C1D6u;
        }
        uint32_t temp = rol32(a, 5) + f + e + k + w[i];
        e = d;
        d = c;
        c = rol32(b, 30);
        b = a;
        a = temp;
    }

    state[0] += a;
    state[1] += b;
    state[2] += c;
    state[3] += d;
    state[4] += e;
}

static void sha1_init(sha1_ctx *ctx) {
    ctx->state[0] = 0x67452301u;
    ctx->state[1] = 0xEFCDAB89u;
    ctx->state[2] = 0x98BADCFEu;
    ctx->state[3] = 0x10325476u;
    ctx->state[4] = 0xC3D2E1F0u;
    ctx->count = 0;
}

static void sha1_update(sha1_ctx *ctx, const uint8_t *data, size_t len) {
    size_t idx = (size_t)(ctx->count % 64);
    ctx->count += len;
    size_t i = 0;
    if (idx > 0 && idx + len >= 64) {
        memcpy(ctx->buffer + idx, data, 64 - idx);
        sha1_transform(ctx->state, ctx->buffer);
        i = 64 - idx;
        idx = 0;
    }
    while (i + 64 <= len) {
        sha1_transform(ctx->state, data + i);
        i += 64;
    }
    if (i < len) {
        memcpy(ctx->buffer + idx, data + i, len - i);
    }
}

static void sha1_final(sha1_ctx *ctx, uint8_t digest[20]) {
    uint64_t total_bits = ctx->count * 8;
    uint8_t pad = 0x80;
    sha1_update(ctx, &pad, 1);
    pad = 0x00;
    while ((ctx->count % 64) != 56) {
        sha1_update(ctx, &pad, 1);
    }
    uint8_t len_be[8];
    for (int i = 7; i >= 0; i--) {
        len_be[i] = (uint8_t)(total_bits & 0xFF);
        total_bits >>= 8;
    }
    sha1_update(ctx, len_be, 8);
    for (int i = 0; i < 5; i++) {
        digest[i * 4]     = (uint8_t)((ctx->state[i] >> 24) & 0xFF);
        digest[i * 4 + 1] = (uint8_t)((ctx->state[i] >> 16) & 0xFF);
        digest[i * 4 + 2] = (uint8_t)((ctx->state[i] >> 8) & 0xFF);
        digest[i * 4 + 3] = (uint8_t)(ctx->state[i] & 0xFF);
    }
}

static void base64_encode(const uint8_t *in, size_t len, char *out) {
    static const char tbl[] =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    size_t j = 0;
    for (size_t i = 0; i < len; i += 3) {
        uint32_t v = ((uint32_t)in[i]) << 16;
        if (i + 1 < len) v |= ((uint32_t)in[i + 1]) << 8;
        if (i + 2 < len) v |= ((uint32_t)in[i + 2]);
        out[j++] = tbl[(v >> 18) & 0x3F];
        out[j++] = tbl[(v >> 12) & 0x3F];
        out[j++] = (i + 1 < len) ? tbl[(v >> 6) & 0x3F] : '=';
        out[j++] = (i + 2 < len) ? tbl[v & 0x3F] : '=';
    }
    out[j] = '\0';
}

/* ------------------------------------------------------------------------- */
/* Time helpers                                                              */
/* ------------------------------------------------------------------------- */

static int64_t now_ms(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

/* ------------------------------------------------------------------------- */
/* Shared Audio Ring Buffer & Reader Thread                                  */
/* ------------------------------------------------------------------------- */

static volatile sig_atomic_t g_running = 1;
static pthread_mutex_t g_audio_mtx = PTHREAD_MUTEX_INITIALIZER;
static float g_ring[FFT_SIZE];
static size_t g_ring_pos = 0;
static int64_t g_last_nonzero_ms = 0;
static int64_t g_last_chunk_ms = 0;
static const char *g_device_override = NULL;

static void handle_signal(int sig) {
    (void)sig;
    g_running = 0;
}

static void *audio_reader_thread(void *arg) {
    (void)arg;
    static const pa_sample_spec ss = {
        .format = PA_SAMPLE_FLOAT32LE,
        .rate = SAMPLE_RATE,
        .channels = 1
    };
    pa_buffer_attr attr;
    attr.maxlength = (uint32_t)-1;
    attr.tlength   = (uint32_t)-1;
    attr.prebuf    = (uint32_t)-1;
    attr.minreq    = (uint32_t)-1;
    attr.fragsize  = READ_CHUNK * sizeof(float);

    float buf[READ_CHUNK];
    const char *dev = g_device_override ? g_device_override : "@DEFAULT_MONITOR@";

    while (g_running) {
        int error = 0;
        pa_simple *pa = pa_simple_new(
            NULL,
            "Sound Bars Visualizer",
            PA_STREAM_RECORD,
            dev,
            "Desktop Audio Spectrum",
            &ss,
            NULL,
            &attr,
            &error
        );
        if (!pa) {
            usleep(500000);
            continue;
        }

        while (g_running) {
            if (pa_simple_read(pa, buf, sizeof(buf), &error) < 0) {
                break;
            }
            float energy = 0.0f;
            for (int i = 0; i < READ_CHUNK; i++) {
                energy += buf[i] * buf[i];
            }
            float rms = sqrtf(energy / (float)READ_CHUNK);
            int64_t t = now_ms();

            pthread_mutex_lock(&g_audio_mtx);
            for (int i = 0; i < READ_CHUNK; i++) {
                g_ring[g_ring_pos] = buf[i];
                g_ring_pos = (g_ring_pos + 1) % FFT_SIZE;
            }
            g_last_chunk_ms = t;
            if (rms > 0.0004f) {
                g_last_nonzero_ms = t;
            }
            pthread_mutex_unlock(&g_audio_mtx);
        }

        pa_simple_free(pa);
        if (g_running) {
            usleep(400000);
        }
    }
    return NULL;
}

/* ------------------------------------------------------------------------- */
/* FFT & Perceptual 64-Band Spectrum Analyzer                                */
/* ------------------------------------------------------------------------- */

typedef struct {
    float *in;
    fftwf_complex *out;
    fftwf_plan plan;
    float window[FFT_SIZE];
    float band_low[NUM_BANDS];
    float band_high[NUM_BANDS];
    float band_weight[NUM_BANDS];
    float smooth[NUM_BANDS];
    float agc_peak;
} spectrum_t;

static void spectrum_init(spectrum_t *sp) {
    sp->in = fftwf_alloc_real(FFT_SIZE);
    sp->out = fftwf_alloc_complex(FFT_SIZE / 2 + 1);
    sp->plan = fftwf_plan_dft_r2c_1d(FFT_SIZE, sp->in, sp->out, FFTW_ESTIMATE);

    for (int i = 0; i < FFT_SIZE; i++) {
        sp->window[i] = 0.5f * (1.0f - cosf(2.0f * (float)M_PI * (float)i / (float)(FFT_SIZE - 1)));
    }

    const float f_min = 42.0f;
    const float f_max = 15000.0f;
    const float bin_hz = (float)SAMPLE_RATE / (float)FFT_SIZE;

    for (int b = 0; b < NUM_BANDS; b++) {
        float t0 = (float)b / (float)NUM_BANDS;
        float t1 = (float)(b + 1) / (float)NUM_BANDS;
        float f0 = f_min * powf(f_max / f_min, t0);
        float f1 = f_min * powf(f_max / f_min, t1);
        sp->band_low[b] = f0 / bin_hz;
        sp->band_high[b] = f1 / bin_hz;
        /* Gentle perceptual tilt so mids & highs stay vibrant alongside bass */
        float fc = sqrtf(f0 * f1);
        sp->band_weight[b] = powf(fc / 180.0f, 0.36f);
        sp->smooth[b] = 0.0f;
    }
    sp->agc_peak = 0.15f;
}

static void spectrum_free(spectrum_t *sp) {
    fftwf_destroy_plan(sp->plan);
    fftwf_free(sp->in);
    fftwf_free(sp->out);
}

static int spectrum_compute(spectrum_t *sp, float out_bars[NUM_BANDS]) {
    int64_t t = now_ms();
    int active = 0;

    pthread_mutex_lock(&g_audio_mtx);
    bool stream_fresh = (t - g_last_chunk_ms) < 120;
    bool has_sound = (t - g_last_nonzero_ms) < 450;
    size_t pos = g_ring_pos;
    if (stream_fresh && has_sound) {
        active = 1;
        for (int i = 0; i < FFT_SIZE; i++) {
            float sample = g_ring[(pos + i) % FFT_SIZE];
            sp->in[i] = sample * sp->window[i];
        }
    }
    pthread_mutex_unlock(&g_audio_mtx);

    float raw[NUM_BANDS];
    if (!active) {
        for (int b = 0; b < NUM_BANDS; b++) {
            sp->smooth[b] *= 0.80f;
            if (sp->smooth[b] < 0.001f) sp->smooth[b] = 0.0f;
            out_bars[b] = sp->smooth[b];
        }
        sp->agc_peak = sp->agc_peak * 0.99f + 0.15f * 0.01f;
        return 0;
    }

    fftwf_execute(sp->plan);

    const int max_bin = FFT_SIZE / 2;
    float mag[FFT_SIZE / 2 + 1];
    const float inv_n = 2.0f / (float)FFT_SIZE;
    for (int i = 0; i <= max_bin; i++) {
        float re = sp->out[i][0];
        float im = sp->out[i][1];
        mag[i] = sqrtf(re * re + im * im) * inv_n;
    }

    float frame_max = 0.0f;
    for (int b = 0; b < NUM_BANDS; b++) {
        float lo = sp->band_low[b];
        float hi = sp->band_high[b];
        float val = 0.0f;

        if (hi - lo < 1.0f) {
            /* Sub-bin linear interpolation for smooth bass bands */
            float mid = 0.5f * (lo + hi);
            int i0 = (int)floorf(mid);
            int i1 = i0 + 1;
            if (i0 < 1) i0 = 1;
            if (i1 > max_bin) i1 = max_bin;
            float frac = mid - (float)i0;
            val = mag[i0] * (1.0f - frac) + mag[i1] * frac;
        } else {
            int i0 = (int)floorf(lo);
            int i1 = (int)ceilf(hi);
            if (i0 < 1) i0 = 1;
            if (i1 > max_bin) i1 = max_bin;
            float sum = 0.0f;
            float peak = 0.0f;
            int cnt = 0;
            for (int i = i0; i <= i1; i++) {
                sum += mag[i];
                if (mag[i] > peak) peak = mag[i];
                cnt++;
            }
            float avg = (cnt > 0) ? (sum / (float)cnt) : 0.0f;
            /* Blend RMS/avg and peak for punchy musical response */
            val = 0.60f * avg + 0.40f * peak;
        }

        val *= sp->band_weight[b];
        raw[b] = val;
        if (val > frame_max) frame_max = val;
    }

    /* Smooth Automatic Gain Control */
    float target_peak = frame_max;
    if (target_peak < 0.025f) target_peak = 0.025f;
    if (target_peak > sp->agc_peak) {
        sp->agc_peak += (target_peak - sp->agc_peak) * 0.18f;
    } else {
        sp->agc_peak += (target_peak - sp->agc_peak) * 0.015f;
    }
    if (sp->agc_peak < 0.025f) sp->agc_peak = 0.025f;

    /* Perceptual compression */
    float norm[NUM_BANDS];
    for (int b = 0; b < NUM_BANDS; b++) {
        float n = raw[b] / (sp->agc_peak * 1.05f);
        if (n < 0.0f) n = 0.0f;
        if (n > 1.35f) n = 1.35f;
        /* Soft knee + power curve for rich visual range */
        float c = log1pf(n * 3.8f) / log1pf(3.8f);
        c = powf(c, 1.15f);
        if (c > 1.0f) c = 1.0f;
        norm[b] = c;
    }

    /* Subtle spatial smoothing across adjacent bars for cohesive wave look */
    for (int b = 0; b < NUM_BANDS; b++) {
        float prev = (b > 0) ? norm[b - 1] : norm[b];
        float next = (b + 1 < NUM_BANDS) ? norm[b + 1] : norm[b];
        float spatial = 0.16f * prev + 0.68f * norm[b] + 0.16f * next;

        /* Fast attack, smooth release */
        float cur = sp->smooth[b];
        float coeff = (spatial > cur) ? 0.58f : 0.24f;
        cur += (spatial - cur) * coeff;
        sp->smooth[b] = cur;
        out_bars[b] = cur;
    }

    return 1;
}

/* ------------------------------------------------------------------------- */
/* Minimal RFC-6455 WebSocket Server                                         */
/* ------------------------------------------------------------------------- */

typedef struct {
    int fd;
    bool handshake_done;
    char req_buf[2048];
    size_t req_len;
} ws_client_t;

static void ws_close_client(ws_client_t *c) {
    if (c->fd >= 0) {
        close(c->fd);
        c->fd = -1;
    }
    c->handshake_done = false;
    c->req_len = 0;
}

static bool ws_send_all(int fd, const void *buf, size_t len) {
    const uint8_t *p = (const uint8_t *)buf;
    size_t sent = 0;
    while (sent < len) {
        ssize_t n = send(fd, p + sent, len - sent, MSG_NOSIGNAL);
        if (n < 0) {
            if (errno == EINTR) continue;
            return false;
        }
        if (n == 0) return false;
        sent += (size_t)n;
    }
    return true;
}

static bool ws_send_frame(int fd, uint8_t opcode, const void *payload, size_t len) {
    uint8_t header[10];
    size_t hlen = 0;
    header[0] = (uint8_t)(0x80 | (opcode & 0x0F));
    if (len < 126) {
        header[1] = (uint8_t)len;
        hlen = 2;
    } else if (len <= 65535) {
        header[1] = 126;
        header[2] = (uint8_t)((len >> 8) & 0xFF);
        header[3] = (uint8_t)(len & 0xFF);
        hlen = 4;
    } else {
        return false;
    }
    if (!ws_send_all(fd, header, hlen)) return false;
    if (len > 0 && !ws_send_all(fd, payload, len)) return false;
    return true;
}

static bool ws_try_handshake(ws_client_t *c) {
    char *end = strstr(c->req_buf, "\r\n\r\n");
    if (!end) return false;

    const char *key_hdr = NULL;
    const char *p = c->req_buf;
    while (p < end) {
        if (strncasecmp(p, "Sec-WebSocket-Key:", 18) == 0) {
            key_hdr = p + 18;
            break;
        }
        const char *nl = strstr(p, "\r\n");
        if (!nl) break;
        p = nl + 2;
    }
    if (!key_hdr) {
        ws_close_client(c);
        return false;
    }
    while (*key_hdr == ' ' || *key_hdr == '\t') key_hdr++;
    const char *key_end = strstr(key_hdr, "\r\n");
    if (!key_end || (key_end - key_hdr) > 128) {
        ws_close_client(c);
        return false;
    }

    char concat[256];
    size_t klen = (size_t)(key_end - key_hdr);
    static const char magic[] = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
    memcpy(concat, key_hdr, klen);
    memcpy(concat + klen, magic, sizeof(magic)); /* includes NUL */

    sha1_ctx sha;
    uint8_t digest[20];
    sha1_init(&sha);
    sha1_update(&sha, (const uint8_t *)concat, strlen(concat));
    sha1_final(&sha, digest);

    char accept_b64[64];
    base64_encode(digest, 20, accept_b64);

    char resp[512];
    int rlen = snprintf(
        resp, sizeof(resp),
        "HTTP/1.1 101 Switching Protocols\r\n"
        "Upgrade: websocket\r\n"
        "Connection: Upgrade\r\n"
        "Sec-WebSocket-Accept: %s\r\n\r\n",
        accept_b64
    );
    if (!ws_send_all(c->fd, resp, (size_t)rlen)) {
        ws_close_client(c);
        return false;
    }
    c->handshake_done = true;
    return true;
}

static void ws_handle_client_read(ws_client_t *c) {
    if (!c->handshake_done) {
        size_t avail = sizeof(c->req_buf) - 1 - c->req_len;
        if (avail == 0) {
            ws_close_client(c);
            return;
        }
        ssize_t n = recv(c->fd, c->req_buf + c->req_len, avail, 0);
        if (n <= 0) {
            ws_close_client(c);
            return;
        }
        c->req_len += (size_t)n;
        c->req_buf[c->req_len] = '\0';
        ws_try_handshake(c);
        return;
    }

    /* Read & discard incoming WebSocket frames; answer pings and close cleanly */
    uint8_t buf[256];
    ssize_t n = recv(c->fd, buf, sizeof(buf), 0);
    if (n <= 0) {
        ws_close_client(c);
        return;
    }
    uint8_t opcode = buf[0] & 0x0F;
    if (opcode == 0x8) {
        /* Close frame */
        ws_send_frame(c->fd, 0x8, NULL, 0);
        ws_close_client(c);
    } else if (opcode == 0x9) {
        /* Ping -> Pong */
        ws_send_frame(c->fd, 0xA, NULL, 0);
    }
}

/* ------------------------------------------------------------------------- */
/* Singleton lock & daemonize helpers                                        */
/* ------------------------------------------------------------------------- */

static int acquire_singleton_lock(void) {
    char path[256];
    const char *runtime = getenv("XDG_RUNTIME_DIR");
    if (runtime && runtime[0] == '/') {
        snprintf(path, sizeof(path), "%s/soundbars-audio.lock", runtime);
    } else {
        snprintf(path, sizeof(path), "/tmp/soundbars-audio-%u.lock", (unsigned)getuid());
    }
    int fd = open(path, O_CREAT | O_RDWR, 0600);
    if (fd < 0) return -1;
    if (flock(fd, LOCK_EX | LOCK_NB) < 0) {
        close(fd);
        return -2; /* Already running */
    }
    return fd;
}

static void daemonize(void) {
    pid_t pid = fork();
    if (pid < 0) _exit(1);
    if (pid > 0) _exit(0);
    setsid();
    pid = fork();
    if (pid < 0) _exit(1);
    if (pid > 0) _exit(0);
    int devnull = open("/dev/null", O_RDWR);
    if (devnull >= 0) {
        dup2(devnull, STDIN_FILENO);
        dup2(devnull, STDOUT_FILENO);
        dup2(devnull, STDERR_FILENO);
        if (devnull > 2) close(devnull);
    }
}

/* ------------------------------------------------------------------------- */
/* Main                                                                      */
/* ------------------------------------------------------------------------- */

int main(int argc, char **argv) {
    bool run_daemon = false;
    bool keep_alive = false;
    int port = WS_PORT;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--daemon") == 0) {
            run_daemon = true;
        } else if (strcmp(argv[i], "--keep-alive") == 0) {
            keep_alive = true;
        } else if (strcmp(argv[i], "--port") == 0 && i + 1 < argc) {
            port = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--device") == 0 && i + 1 < argc) {
            g_device_override = argv[++i];
        }
    }

    if (!g_device_override) {
        const char *env_dev = getenv("SOUNDBARS_DEVICE");
        if (env_dev && env_dev[0]) g_device_override = env_dev;
    }

    /* Check lock BEFORE daemonizing so duplicate calls exit instantly */
    int lock_fd = acquire_singleton_lock();
    if (lock_fd == -2) {
        return 0; /* Already running */
    }
    if (lock_fd < 0) {
        fprintf(stderr, "soundbars-audio: failed to create lock file\n");
        return 1;
    }

    if (run_daemon) {
        daemonize();
        /* Re-acquire lock in grandchild? flock is inherited across fork! */
    }

    signal(SIGINT, handle_signal);
    signal(SIGTERM, handle_signal);
    signal(SIGPIPE, SIG_IGN);

    int listen_fd = socket(AF_INET, SOCK_STREAM, 0);
    if (listen_fd < 0) {
        perror("socket");
        return 1;
    }
    int opt = 1;
    setsockopt(listen_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    fcntl(listen_fd, F_SETFL, O_NONBLOCK);

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons((uint16_t)port);
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);

    if (bind(listen_fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        perror("bind");
        close(listen_fd);
        return 1;
    }
    if (listen(listen_fd, 8) < 0) {
        perror("listen");
        close(listen_fd);
        return 1;
    }

    pthread_t audio_tid;
    pthread_create(&audio_tid, NULL, audio_reader_thread, NULL);

    spectrum_t sp;
    spectrum_init(&sp);

    ws_client_t clients[MAX_CLIENTS];
    for (int i = 0; i < MAX_CLIENTS; i++) {
        clients[i].fd = -1;
        clients[i].handshake_done = false;
        clients[i].req_len = 0;
    }

    int64_t last_frame_ms = now_ms();
    int64_t last_had_client_ms = now_ms();
    float bars[NUM_BANDS];
    char payload[1024];

    while (g_running) {
        struct pollfd pfds[MAX_CLIENTS + 1];
        int map[MAX_CLIENTS + 1];
        int nfds = 0;

        pfds[nfds].fd = listen_fd;
        pfds[nfds].events = POLLIN;
        map[nfds] = -1;
        nfds++;

        int active_clients = 0;
        for (int i = 0; i < MAX_CLIENTS; i++) {
            if (clients[i].fd >= 0) {
                pfds[nfds].fd = clients[i].fd;
                pfds[nfds].events = POLLIN;
                map[nfds] = i;
                nfds++;
                active_clients++;
            }
        }

        int64_t t = now_ms();
        int timeout = (int)(FRAME_MS - (t - last_frame_ms));
        if (timeout < 1) timeout = 1;
        if (timeout > FRAME_MS) timeout = FRAME_MS;

        int pr = poll(pfds, (nfds_t)nfds, timeout);
        if (pr > 0) {
            for (int k = 0; k < nfds; k++) {
                if (!(pfds[k].revents & (POLLIN | POLLERR | POLLHUP))) continue;
                if (map[k] == -1) {
                    int cfd = accept(listen_fd, NULL, NULL);
                    if (cfd >= 0) {
                        fcntl(cfd, F_SETFL, O_NONBLOCK);
                        int nodelay = 1;
                        setsockopt(cfd, IPPROTO_TCP, TCP_NODELAY, &nodelay, sizeof(nodelay));
                        bool placed = false;
                        for (int i = 0; i < MAX_CLIENTS; i++) {
                            if (clients[i].fd < 0) {
                                clients[i].fd = cfd;
                                clients[i].handshake_done = false;
                                clients[i].req_len = 0;
                                placed = true;
                                break;
                            }
                        }
                        if (!placed) close(cfd);
                    }
                } else {
                    ws_handle_client_read(&clients[map[k]]);
                }
            }
        }

        t = now_ms();
        if (active_clients > 0) {
            last_had_client_ms = t;
        } else if (!keep_alive && (t - last_had_client_ms) > (IDLE_EXIT_SECONDS * 1000)) {
            break;
        }

        if ((t - last_frame_ms) >= FRAME_MS) {
            last_frame_ms = t;
            int live = spectrum_compute(&sp, bars);

            /* Format compact frame: "<live>,0.123,0.456,..." */
            int pos = snprintf(payload, sizeof(payload), "%d", live);
            for (int b = 0; b < NUM_BANDS; b++) {
                pos += snprintf(payload + pos, sizeof(payload) - (size_t)pos, ",%.3f", bars[b]);
            }

            for (int i = 0; i < MAX_CLIENTS; i++) {
                if (clients[i].fd >= 0 && clients[i].handshake_done) {
                    if (!ws_send_frame(clients[i].fd, 0x1, payload, (size_t)pos)) {
                        ws_close_client(&clients[i]);
                    }
                }
            }
        }
    }

    g_running = 0;
    for (int i = 0; i < MAX_CLIENTS; i++) {
        ws_close_client(&clients[i]);
    }
    close(listen_fd);
    spectrum_free(&sp);
    close(lock_fd);
    return 0;
}
