/* mvcc.c -- C backend for the MVCCStore master class contract.
 *
 * Snapshot isolation with write-write conflict detection and atomic commit.
 * Keys and values are opaque byte strings at this ABI, and two keys are one
 * key when their bytes are equal.  The ctypes adapter gives each Python key
 * a number, the same one for the keys that Python calls equal, and encodes
 * values with pickle, so arbitrary pickleable Python values (including
 * nested containers and strings) round-trip.
 *
 * A call that gets no memory changes nothing and says so: mv_init_put is 0,
 * mv_tx_put, mv_tx_delete and mv_tx_commit are -1, mv_new, mv_begin and
 * mv_snapshot are NULL.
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
 *                1 staged, 0 the transaction is closed
 *   int        mv_tx_commit(Tx *tx);
 *                1 committed, 0 a conflict or a closed transaction; after
 *                -1 the transaction is open and can be committed again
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

/* Room for MORE keys after those of the store; 0 when there is no memory. */
static int reserve_keys(MVCCStore *s, int more) {
    int nc = s->cap ? s->cap : 8;
    KeyHist *nk;
    if (s->n + more <= s->cap) return 1;
    while (nc < s->n + more) nc *= 2;
    nk = (KeyHist *)realloc(s->keys, (size_t)nc * sizeof(KeyHist));
    if (!nk) return 0;
    s->keys = nk;
    s->cap = nc;
    return 1;
}

static KeyHist *ensure_key(MVCCStore *s, const unsigned char *k, size_t kn) {
    KeyHist *kh = find_key(s, k, kn);
    if (kh) return kh;
    if (!reserve_keys(s, 1)) return NULL;
    kh = &s->keys[s->n];
    memset(kh, 0, sizeof(*kh));
    kh->key = bytes_copy(k, kn);
    if (kn > 0 && !kh->key.p) return NULL;
    s->n++;
    return kh;
}

/* Room for one more version of a key; 0 when there is no memory. */
static int reserve_version(KeyHist *kh) {
    int nc = kh->cap ? kh->cap * 2 : 4;
    VerEnt *nv;
    if (kh->n < kh->cap) return 1;
    nv = (VerEnt *)realloc(kh->vers, (size_t)nc * sizeof(VerEnt));
    if (!nv) return 0;
    kh->vers = nv;
    kh->cap = nc;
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
    VerEnt *first;
    int j;
    if (!s) return 0;
    first = (VerEnt *)calloc(1, sizeof(VerEnt));
    if (!first) return 0;
    first->present = 1;
    first->val = bytes_copy(v, vn);
    kh = (vn > 0 && !first->val.p) ? NULL : ensure_key(s, k, kn);
    if (!kh) {
        bytes_free(&first->val);
        free(first);
        return 0;
    }
    for (j = 0; j < kh->n; j++) bytes_free(&kh->vers[j].val);
    free(kh->vers);
    kh->vers = first;
    kh->n = 1;
    kh->cap = 1;
    return 1;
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

static void put_u32(unsigned char *buf, size_t *len, uint32_t v) {
    buf[(*len)++] = (unsigned char)(v & 0xffu);
    buf[(*len)++] = (unsigned char)((v >> 8) & 0xffu);
    buf[(*len)++] = (unsigned char)((v >> 16) & 0xffu);
    buf[(*len)++] = (unsigned char)((v >> 24) & 0xffu);
}

static void put_bytes(unsigned char *buf, size_t *len,
                      const unsigned char *src, size_t n) {
    if (n > 0) memcpy(buf + *len, src, n);
    *len += n;
}

unsigned char *mv_snapshot(MVCCStore *s, size_t *outn) {
    unsigned char *buf;
    size_t need = 4, len = 0;
    int i;
    uint32_t count = 0;
    if (!s || !outn) return NULL;
    for (i = 0; i < s->n; i++) {
        int present = 0;
        const unsigned char *v = NULL;
        size_t vn = 0;
        latest(&s->keys[i], s->version, &present, &v, &vn);
        if (!present) continue;
        count++;
        need += 8 + s->keys[i].key.n + vn;
    }
    buf = (unsigned char *)malloc(need);
    if (!buf) return NULL;
    put_u32(buf, &len, count);
    for (i = 0; i < s->n; i++) {
        int present = 0;
        const unsigned char *v = NULL;
        size_t vn = 0;
        latest(&s->keys[i], s->version, &present, &v, &vn);
        if (!present) continue;
        put_u32(buf, &len, (uint32_t)s->keys[i].key.n);
        put_u32(buf, &len, (uint32_t)vn);
        put_bytes(buf, &len, s->keys[i].key.p, s->keys[i].key.n);
        put_bytes(buf, &len, v, vn);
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
    Bytes val = bytes_copy(v, present ? vn : 0);
    if (val.n > 0 && !val.p) return -1;
    if (idx < 0) {
        if (tx->n == tx->cap) {
            int nc = tx->cap ? tx->cap * 2 : 4;
            Write *nw = (Write *)realloc(tx->writes, (size_t)nc * sizeof(Write));
            if (!nw) {
                bytes_free(&val);
                return -1;
            }
            tx->writes = nw;
            tx->cap = nc;
        }
        idx = tx->n;
        w = &tx->writes[idx];
        memset(w, 0, sizeof(*w));
        w->key = bytes_copy(k, kn);
        if (kn > 0 && !w->key.p) {
            bytes_free(&val);
            return -1;
        }
        tx->n++;
    }
    w = &tx->writes[idx];
    bytes_free(&w->val);
    w->present = present;
    w->val = val;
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

/* Every allocation comes before the first change, so a refused one leaves the
 * store and the transaction as they were.  New keys wait behind the keys of
 * the store, where nothing sees them, until no step can fail; the keys and
 * the values then pass from the transaction to the store. */
int mv_tx_commit(Tx *tx) {
    int i, fresh = 0;
    MVCCStore *s;
    if (!tx || tx->closed) return 0;
    s = tx->store;
    for (i = 0; i < tx->n; i++) {
        KeyHist *kh = find_key(s, tx->writes[i].key.p, tx->writes[i].key.n);
        if (!kh) {
            fresh++;
        } else if (kh->n > 0 && kh->vers[kh->n - 1].ver > tx->snapshot) {
            tx->closed = 1;
            tx_clear_writes(tx);
            return 0;
        }
    }
    if (!reserve_keys(s, fresh)) return -1;
    fresh = 0;
    for (i = 0; i < tx->n; i++) {
        KeyHist *kh = find_key(s, tx->writes[i].key.p, tx->writes[i].key.n);
        if (!kh) {
            kh = &s->keys[s->n + fresh];
            memset(kh, 0, sizeof(*kh));
            fresh++;
        }
        if (!reserve_version(kh)) {
            while (fresh > 0) free(s->keys[s->n + --fresh].vers);
            return -1;
        }
    }
    s->version++;
    for (i = 0; i < tx->n; i++) {
        Write *w = &tx->writes[i];
        KeyHist *kh = find_key(s, w->key.p, w->key.n);
        VerEnt *e;
        if (!kh) {
            kh = &s->keys[s->n++];
            kh->key = w->key;
            memset(&w->key, 0, sizeof(w->key));
        }
        e = &kh->vers[kh->n++];
        e->ver = s->version;
        e->present = w->present;
        e->val = w->val;
        memset(&w->val, 0, sizeof(w->val));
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
