/* mvcc.c -- C backend for the MVCCStore master class contract.
 *
 * Snapshot isolation with write-write conflict detection and atomic commit.
 * Keys and values are opaque byte strings at this ABI; the ctypes adapter
 * encodes Python keys/values with pickle, so arbitrary pickleable Python
 * objects (including nested containers and strings) round-trip.  Master
 * tests use string keys and integer values; key equality is by encoded key
 * bytes (exact Python-object identity is not preserved between separate
 * but equal key objects of different types, e.g. 1 vs True).
 *
 * ABI (compiled as a shared library and called through ctypes):
 *   MVCCStore *mv_new(void);
 *   void       mv_free(MVCCStore *s);
 *   int        mv_init_put(MVCCStore *s, const unsigned char *k, size_t kn,
 *                          const unsigned char *v, size_t vn);
 *   int64_t    mv_version(MVCCStore *s);
 *   int        mv_get(MVCCStore *s, const unsigned char *k, size_t kn,
 *                     const unsigned char **out, size_t *outn);
 *   unsigned char *mv_snapshot(MVCCStore *s, size_t *outn);
 *   Tx        *mv_begin(MVCCStore *s);
 *   int        mv_tx_get(Tx *tx, const unsigned char *k, size_t kn,
 *                        const unsigned char **out, size_t *outn);
 *   int        mv_tx_put(Tx *tx, const unsigned char *k, size_t kn,
 *                        const unsigned char *v, size_t vn);
 *   int        mv_tx_delete(Tx *tx, const unsigned char *k, size_t kn);
 *   int        mv_tx_commit(Tx *tx);
 *   void       mv_tx_rollback(Tx *tx);
 *   void       mv_tx_free(Tx *tx);
 *   void       mv_free_text(void *p);
 *
 * mv_snapshot returns malloc'd binary data:
 *   uint32_le count
 *   repeated: uint32_le klen, uint32_le vlen, key bytes, value bytes
 */

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct Bytes {
    unsigned char *p;
    size_t n;
} Bytes;

typedef struct VerEnt {
    long long ver;
    int present;
    Bytes val;
} VerEnt;

typedef struct KeyHist {
    Bytes key;
    VerEnt *vers;
    int n;
    int cap;
} KeyHist;

typedef struct MVCCStore {
    long long version;
    KeyHist *keys;
    int n;
    int cap;
} MVCCStore;

typedef struct Write {
    Bytes key;
    int present;
    Bytes val;
} Write;

typedef struct Tx {
    MVCCStore *store;
    long long snapshot;
    Write *writes;
    int n;
    int cap;
    int closed;
} Tx;

static Bytes bytes_copy(const unsigned char *p, size_t n) {
    Bytes b;
    b.n = n;
    b.p = NULL;
    if (n > 0) {
        b.p = (unsigned char *)malloc(n);
        if (b.p) memcpy(b.p, p, n);
    }
    return b;
}

static void bytes_free(Bytes *b) {
    if (b) {
        free(b->p);
        b->p = NULL;
        b->n = 0;
    }
}

static int bytes_eq(const Bytes *a, const unsigned char *p, size_t n) {
    return a->n == n && (n == 0 || memcmp(a->p, p, n) == 0);
}

MVCCStore *mv_new(void) {
    MVCCStore *s = (MVCCStore *)calloc(1, sizeof(MVCCStore));
    if (!s) return NULL;
    s->version = 0;
    s->keys = NULL;
    s->n = 0;
    s->cap = 0;
    return s;
}

void mv_free(MVCCStore *s) {
    int i, j;
    if (!s) return;
    for (i = 0; i < s->n; i++) {
        bytes_free(&s->keys[i].key);
        for (j = 0; j < s->keys[i].n; j++) {
            bytes_free(&s->keys[i].vers[j].val);
        }
        free(s->keys[i].vers);
    }
    free(s->keys);
    free(s);
}

static KeyHist *find_key(MVCCStore *s, const unsigned char *k, size_t kn) {
    int i;
    for (i = 0; i < s->n; i++) {
        if (bytes_eq(&s->keys[i].key, k, kn)) return &s->keys[i];
    }
    return NULL;
}

static KeyHist *ensure_key(MVCCStore *s, const unsigned char *k, size_t kn) {
    KeyHist *kh = find_key(s, k, kn);
    if (kh) return kh;
    if (s->n == s->cap) {
        int nc = s->cap ? s->cap * 2 : 8;
        KeyHist *nk = (KeyHist *)realloc(s->keys, (size_t)nc * sizeof(KeyHist));
        if (!nk) return NULL;
        s->keys = nk;
        s->cap = nc;
    }
    kh = &s->keys[s->n];
    memset(kh, 0, sizeof(*kh));
    kh->key = bytes_copy(k, kn);
    if (kn > 0 && !kh->key.p) return NULL;
    s->n++;
    return kh;
}

static int hist_append(KeyHist *kh, long long ver, int present,
                       const unsigned char *v, size_t vn) {
    VerEnt *e;
    if (kh->n == kh->cap) {
        int nc = kh->cap ? kh->cap * 2 : 4;
        VerEnt *nv = (VerEnt *)realloc(kh->vers, (size_t)nc * sizeof(VerEnt));
        if (!nv) return 0;
        kh->vers = nv;
        kh->cap = nc;
    }
    e = &kh->vers[kh->n];
    memset(e, 0, sizeof(*e));
    e->ver = ver;
    e->present = present;
    if (present) {
        e->val = bytes_copy(v, vn);
        if (vn > 0 && !e->val.p) return 0;
    }
    kh->n++;
    return 1;
}

static int latest(KeyHist *kh, long long upto, int *present,
                  const unsigned char **val, size_t *vn) {
    int found = 0;
    int i;
    *present = 0;
    *val = NULL;
    *vn = 0;
    if (!kh) return 0;
    for (i = 0; i < kh->n; i++) {
        if (kh->vers[i].ver <= upto) {
            found = 1;
            *present = kh->vers[i].present;
            if (*present) {
                *val = kh->vers[i].val.p;
                *vn = kh->vers[i].val.n;
            } else {
                *val = NULL;
                *vn = 0;
            }
        } else {
            break;
        }
    }
    return found;
}

int mv_init_put(MVCCStore *s, const unsigned char *k, size_t kn,
                const unsigned char *v, size_t vn) {
    KeyHist *kh;
    int j;
    if (!s) return 0;
    kh = ensure_key(s, k, kn);
    if (!kh) return 0;
    for (j = 0; j < kh->n; j++) bytes_free(&kh->vers[j].val);
    free(kh->vers);
    kh->vers = NULL;
    kh->n = 0;
    kh->cap = 0;
    return hist_append(kh, 0, 1, v, vn);
}

long long mv_version(MVCCStore *s) {
    return s ? s->version : 0;
}

int mv_get(MVCCStore *s, const unsigned char *k, size_t kn,
           const unsigned char **out, size_t *outn) {
    KeyHist *kh;
    int present = 0;
    if (!s) return 0;
    kh = find_key(s, k, kn);
    if (!kh) return 0;
    latest(kh, s->version, &present, out, outn);
    return present ? 1 : 0;
}

static void buf_put_u32(unsigned char **buf, size_t *len, size_t *cap,
                        uint32_t v) {
    size_t need = *len + 4;
    if (need > *cap) {
        size_t nc = *cap ? *cap : 64;
        while (nc < need) nc *= 2;
        unsigned char *nb = (unsigned char *)realloc(*buf, nc);
        if (!nb) return;
        *buf = nb;
        *cap = nc;
    }
    if (*buf && *len + 4 <= *cap) {
        unsigned char *p = *buf + *len;
        p[0] = (unsigned char)(v & 0xffu);
        p[1] = (unsigned char)((v >> 8) & 0xffu);
        p[2] = (unsigned char)((v >> 16) & 0xffu);
        p[3] = (unsigned char)((v >> 24) & 0xffu);
        *len += 4;
    }
}

static void buf_put_bytes(unsigned char **buf, size_t *len, size_t *cap,
                          const unsigned char *src, size_t n) {
    size_t need = *len + n;
    if (need > *cap) {
        size_t nc = *cap ? *cap : 64;
        while (nc < need) nc *= 2;
        unsigned char *nb = (unsigned char *)realloc(*buf, nc);
        if (!nb) return;
        *buf = nb;
        *cap = nc;
    }
    if (*buf && *len + n <= *cap) {
        if (n > 0) memcpy(*buf + *len, src, n);
        *len += n;
    }
}

unsigned char *mv_snapshot(MVCCStore *s, size_t *outn) {
    unsigned char *buf = NULL;
    size_t len = 0, cap = 0;
    int i;
    uint32_t count = 0;
    if (!s || !outn) return NULL;
    for (i = 0; i < s->n; i++) {
        int present = 0;
        const unsigned char *v = NULL;
        size_t vn = 0;
        latest(&s->keys[i], s->version, &present, &v, &vn);
        if (present) count++;
    }
    buf_put_u32(&buf, &len, &cap, count);
    for (i = 0; i < s->n; i++) {
        int present = 0;
        const unsigned char *v = NULL;
        size_t vn = 0;
        latest(&s->keys[i], s->version, &present, &v, &vn);
        if (!present) continue;
        buf_put_u32(&buf, &len, &cap, (uint32_t)s->keys[i].key.n);
        buf_put_u32(&buf, &len, &cap, (uint32_t)vn);
        buf_put_bytes(&buf, &len, &cap, s->keys[i].key.p, s->keys[i].key.n);
        buf_put_bytes(&buf, &len, &cap, v, vn);
    }
    *outn = len;
    return buf;
}

Tx *mv_begin(MVCCStore *s) {
    Tx *tx;
    if (!s) return NULL;
    tx = (Tx *)calloc(1, sizeof(Tx));
    if (!tx) return NULL;
    tx->store = s;
    tx->snapshot = s->version;
    tx->writes = NULL;
    tx->n = 0;
    tx->cap = 0;
    tx->closed = 0;
    return tx;
}

static int find_write(Tx *tx, const unsigned char *k, size_t kn) {
    int i;
    for (i = 0; i < tx->n; i++) {
        if (bytes_eq(&tx->writes[i].key, k, kn)) return i;
    }
    return -1;
}

static void tx_clear_writes(Tx *tx) {
    int i;
    for (i = 0; i < tx->n; i++) {
        bytes_free(&tx->writes[i].key);
        bytes_free(&tx->writes[i].val);
    }
    tx->n = 0;
}

static int tx_set_write(Tx *tx, const unsigned char *k, size_t kn,
                        int present, const unsigned char *v, size_t vn) {
    int idx = find_write(tx, k, kn);
    Write *w;
    if (idx >= 0) {
        w = &tx->writes[idx];
        bytes_free(&w->val);
        w->present = present;
        w->val.p = NULL;
        w->val.n = 0;
        if (present) {
            w->val = bytes_copy(v, vn);
            if (vn > 0 && !w->val.p) return 0;
        }
        return 1;
    }
    if (tx->n == tx->cap) {
        int nc = tx->cap ? tx->cap * 2 : 4;
        Write *nw = (Write *)realloc(tx->writes, (size_t)nc * sizeof(Write));
        if (!nw) return 0;
        tx->writes = nw;
        tx->cap = nc;
    }
    w = &tx->writes[tx->n];
    memset(w, 0, sizeof(*w));
    w->key = bytes_copy(k, kn);
    if (kn > 0 && !w->key.p) return 0;
    w->present = present;
    if (present) {
        w->val = bytes_copy(v, vn);
        if (vn > 0 && !w->val.p) {
            bytes_free(&w->key);
            return 0;
        }
    }
    tx->n++;
    return 1;
}

int mv_tx_get(Tx *tx, const unsigned char *k, size_t kn,
              const unsigned char **out, size_t *outn) {
    int idx;
    KeyHist *kh;
    int present = 0;
    if (!tx) return 0;
    idx = find_write(tx, k, kn);
    if (idx >= 0) {
        Write *w = &tx->writes[idx];
        if (!w->present) return 0;
        *out = w->val.p;
        *outn = w->val.n;
        return 1;
    }
    kh = find_key(tx->store, k, kn);
    if (!kh) return 0;
    latest(kh, tx->snapshot, &present, out, outn);
    return present ? 1 : 0;
}

int mv_tx_put(Tx *tx, const unsigned char *k, size_t kn,
              const unsigned char *v, size_t vn) {
    if (!tx || tx->closed) return 0;
    return tx_set_write(tx, k, kn, 1, v, vn);
}

int mv_tx_delete(Tx *tx, const unsigned char *k, size_t kn) {
    if (!tx || tx->closed) return 0;
    return tx_set_write(tx, k, kn, 0, NULL, 0);
}

int mv_tx_commit(Tx *tx) {
    int i;
    MVCCStore *s;
    long long ver;
    if (!tx || tx->closed) return 0;
    s = tx->store;
    for (i = 0; i < tx->n; i++) {
        KeyHist *kh = find_key(s, tx->writes[i].key.p, tx->writes[i].key.n);
        if (kh && kh->n > 0 && kh->vers[kh->n - 1].ver > tx->snapshot) {
            tx->closed = 1;
            tx_clear_writes(tx);
            return 0;
        }
    }
    s->version++;
    ver = s->version;
    for (i = 0; i < tx->n; i++) {
        KeyHist *kh = ensure_key(s, tx->writes[i].key.p, tx->writes[i].key.n);
        if (!kh) return 0;
        if (!hist_append(kh, ver, tx->writes[i].present,
                         tx->writes[i].val.p, tx->writes[i].val.n)) {
            return 0;
        }
    }
    tx->closed = 1;
    tx_clear_writes(tx);
    return 1;
}

void mv_tx_rollback(Tx *tx) {
    if (!tx || tx->closed) return;
    tx_clear_writes(tx);
    tx->closed = 1;
}

void mv_tx_free(Tx *tx) {
    if (!tx) return;
    tx_clear_writes(tx);
    free(tx->writes);
    free(tx);
}

void mv_free_text(void *p) {
    free(p);
}
