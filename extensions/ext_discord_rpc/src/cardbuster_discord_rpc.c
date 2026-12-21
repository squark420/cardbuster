#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define RPC_OP_HANDSHAKE 0
#define RPC_OP_FRAME     1
#define RPC_OP_CLOSE     2
#define RPC_OP_PING      3
#define RPC_OP_PONG      4

#define RPC_RECONNECT_MS 8000ULL
#define RPC_MAX_FRAME    65536U

static HANDLE g_pipe = INVALID_HANDLE_VALUE;
static int g_ready = 0;
static int g_initialized = 0;
static ULONGLONG g_last_connect_ms = 0;
static uint32_t g_nonce = 1;
static char g_client_id[64] = {0};
static char g_last_activity[2048] = {0};
static int g_has_activity = 0;

static void rpc_disconnect(void) {
    if (g_pipe != INVALID_HANDLE_VALUE) {
        CloseHandle(g_pipe);
        g_pipe = INVALID_HANDLE_VALUE;
    }
    g_ready = 0;
}

static int rpc_write_all(const void* buf, DWORD len) {
    const uint8_t* p = (const uint8_t*)buf;
    DWORD written_total = 0;
    while (written_total < len) {
        DWORD w = 0;
        if (!WriteFile(g_pipe, p + written_total, len - written_total, &w, NULL) || w == 0) {
            return 0;
        }
        written_total += w;
    }
    return 1;
}

static int rpc_send_frame(uint32_t opcode, const char* payload, uint32_t len) {
    if (g_pipe == INVALID_HANDLE_VALUE) return 0;
    uint32_t hdr[2];
    hdr[0] = opcode;
    hdr[1] = len;
    if (!rpc_write_all(hdr, (DWORD)sizeof(hdr))) {
        rpc_disconnect();
        return 0;
    }
    if (len > 0 && payload != NULL) {
        if (!rpc_write_all(payload, (DWORD)len)) {
            rpc_disconnect();
            return 0;
        }
    }
    return 1;
}

static int rpc_read_all(void* buf, DWORD len) {
    uint8_t* p = (uint8_t*)buf;
    DWORD read_total = 0;
    while (read_total < len) {
        DWORD r = 0;
        if (!ReadFile(g_pipe, p + read_total, len - read_total, &r, NULL) || r == 0) {
            return 0;
        }
        read_total += r;
    }
    return 1;
}

static int rpc_send_activity_now(void) {
    if (g_pipe == INVALID_HANDLE_VALUE || !g_ready) return 0;
    char frame[2560];
    int n = 0;
    uint32_t nonce = g_nonce++;
    DWORD pid = GetCurrentProcessId();

    if (g_has_activity && g_last_activity[0] != '\0') {
        n = snprintf(
            frame,
            sizeof(frame),
            "{\"cmd\":\"SET_ACTIVITY\",\"args\":{\"pid\":%lu,\"activity\":%s},\"nonce\":\"%u\"}",
            (unsigned long)pid,
            g_last_activity,
            (unsigned int)nonce
        );
    } else {
        n = snprintf(
            frame,
            sizeof(frame),
            "{\"cmd\":\"SET_ACTIVITY\",\"args\":{\"pid\":%lu,\"activity\":null},\"nonce\":\"%u\"}",
            (unsigned long)pid,
            (unsigned int)nonce
        );
    }

    if (n <= 0 || (size_t)n >= sizeof(frame)) {
        return 0;
    }
    return rpc_send_frame(RPC_OP_FRAME, frame, (uint32_t)n);
}

static int rpc_try_connect(void) {
    if (g_client_id[0] == '\0') return 0;
    g_last_connect_ms = GetTickCount64();

    char pipe_name[64];
    for (int i = 0; i < 10; i++) {
        snprintf(pipe_name, sizeof(pipe_name), "\\\\.\\pipe\\discord-ipc-%d", i);
        HANDLE h = CreateFileA(
            pipe_name,
            GENERIC_READ | GENERIC_WRITE,
            0,
            NULL,
            OPEN_EXISTING,
            0,
            NULL
        );
        if (h != INVALID_HANDLE_VALUE) {
            g_pipe = h;
            g_ready = 0;

            char hs[160];
            int n = snprintf(hs, sizeof(hs), "{\"v\":1,\"client_id\":\"%s\"}", g_client_id);
            if (n > 0 && (size_t)n < sizeof(hs) && rpc_send_frame(RPC_OP_HANDSHAKE, hs, (uint32_t)n)) {
                return 1;
            }
            rpc_disconnect();
        }
    }
    return 0;
}

static void rpc_handle_frame(uint32_t opcode, char* body, uint32_t len) {
    body[len] = '\0';
    if (opcode == RPC_OP_CLOSE) {
        rpc_disconnect();
        g_last_connect_ms = GetTickCount64();
        return;
    }
    if (opcode == RPC_OP_PING) {
        rpc_send_frame(RPC_OP_PONG, body, len);
        return;
    }
    if (opcode == RPC_OP_FRAME) {
        if (!g_ready && strstr(body, "\"evt\":\"READY\"") != NULL) {
            g_ready = 1;
            if (g_has_activity) {
                rpc_send_activity_now();
            }
        }
    }
}

__declspec(dllexport) double __cdecl discord_rpc_init(const char* client_id) {
    if (client_id == NULL || client_id[0] == '\0') {
        return 0.0;
    }

    size_t len = strlen(client_id);
    if (len >= sizeof(g_client_id)) {
        len = sizeof(g_client_id) - 1;
    }

    if (g_initialized && strncmp(g_client_id, client_id, sizeof(g_client_id)) == 0 && g_pipe != INVALID_HANDLE_VALUE) {
        return 1.0;
    }

    rpc_disconnect();
    memcpy(g_client_id, client_id, len);
    g_client_id[len] = '\0';
    g_initialized = 1;
    g_last_activity[0] = '\0';
    g_has_activity = 0;

    return rpc_try_connect() ? 1.0 : 0.0;
}

__declspec(dllexport) double __cdecl discord_rpc_set_activity(const char* activity_json) {
    if (!g_initialized) {
        return 0.0;
    }

    if (activity_json == NULL || activity_json[0] == '\0' || strcmp(activity_json, "null") == 0) {
        g_last_activity[0] = '\0';
        g_has_activity = 0;
    } else {
        size_t len = strlen(activity_json);
        if (len >= sizeof(g_last_activity)) {
            return 0.0;
        }
        memcpy(g_last_activity, activity_json, len + 1);
        g_has_activity = 1;
    }

    if (g_pipe != INVALID_HANDLE_VALUE && g_ready) {
        return rpc_send_activity_now() ? 1.0 : 0.0;
    }
    return 0.0;
}

__declspec(dllexport) double __cdecl discord_rpc_poll(void) {
    if (!g_initialized) {
        return 0.0;
    }

    if (g_pipe == INVALID_HANDLE_VALUE) {
        ULONGLONG now = GetTickCount64();
        if (now - g_last_connect_ms >= RPC_RECONNECT_MS) {
            rpc_try_connect();
        }
        return 0.0;
    }

    static char body_buf[RPC_MAX_FRAME + 1];
    int processed = 0;

    while (g_pipe != INVALID_HANDLE_VALUE && processed < 8) {
        DWORD avail = 0;
        if (!PeekNamedPipe(g_pipe, NULL, 0, NULL, &avail, NULL)) {
            rpc_disconnect();
            g_last_connect_ms = GetTickCount64();
            break;
        }
        if (avail < 8) {
            break;
        }

        uint32_t hdr[2] = {0, 0};
        DWORD peeked = 0;
        if (!PeekNamedPipe(g_pipe, hdr, (DWORD)sizeof(hdr), &peeked, &avail, NULL) || peeked < 8) {
            break;
        }

        uint32_t opcode = hdr[0];
        uint32_t body_len = hdr[1];
        if (body_len > RPC_MAX_FRAME) {
            rpc_disconnect();
            g_last_connect_ms = GetTickCount64();
            break;
        }
        if (avail < 8 + body_len) {
            break;
        }

        if (!rpc_read_all(hdr, (DWORD)sizeof(hdr))) {
            rpc_disconnect();
            g_last_connect_ms = GetTickCount64();
            break;
        }
        if (body_len > 0 && !rpc_read_all(body_buf, (DWORD)body_len)) {
            rpc_disconnect();
            g_last_connect_ms = GetTickCount64();
            break;
        }

        rpc_handle_frame(opcode, body_buf, body_len);
        processed++;
    }

    return g_ready ? 1.0 : 0.0;
}

__declspec(dllexport) double __cdecl discord_rpc_is_ready(void) {
    return (g_pipe != INVALID_HANDLE_VALUE && g_ready) ? 1.0 : 0.0;
}

__declspec(dllexport) double __cdecl discord_rpc_shutdown(void) {
    if (g_pipe != INVALID_HANDLE_VALUE) {
        if (g_ready) {
            g_last_activity[0] = '\0';
            g_has_activity = 0;
            rpc_send_activity_now();
        }
        rpc_send_frame(RPC_OP_CLOSE, "{}", 2);
    }
    rpc_disconnect();
    g_initialized = 0;
    g_client_id[0] = '\0';
    g_last_activity[0] = '\0';
    g_has_activity = 0;
    return 1.0;
}
