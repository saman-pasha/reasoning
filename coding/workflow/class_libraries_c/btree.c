/* btree.c -- C backend for the BTree master class contract.
 *
 * Implements the same top-down split and deletion semantics as the
 * reasoning-owned Python class library (class_libraries/btree.py).
 * Keys are int64_t (the contract declares integers in [-1000000, 1000000];
 * the backend simply uses int64_t and rejects overflow in the adapter).
 *
 * ABI (compiled as a shared library and called through ctypes):
 *   BTree *bt_new(int t);
 *   void   bt_free(BTree *tree);
 *   int    bt_insert(BTree *tree, int64_t key);
 *            1 a new key, 0 a key that is there, -1 no memory: the tree
 *            is valid and holds the keys that it held
 *   int    bt_contains(BTree *tree, int64_t key);
 *   void   bt_delete(BTree *tree, int64_t key);
 *   int    bt_height(BTree *tree);
 *   int    bt_validate(BTree *tree);
 *   char  *bt_keys_json(BTree *tree);
 *   char  *bt_levels_json(BTree *tree);
 *   void   bt_free_text(char *text);
 */

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct Node {
    int leaf;
    int n;
    int nc;
    int cap;
    int64_t *keys;
    struct Node **children;
} Node;

typedef struct BTree {
    int t;
    int cap;
    Node *root;
} BTree;

static Node *node_new(int leaf, int cap) {
    Node *n = (Node *)calloc(1, sizeof(Node));
    if (!n) return NULL;
    n->leaf = leaf;
    n->n = 0;
    n->nc = 0;
    n->cap = cap;
    n->keys = (int64_t *)calloc((size_t)cap, sizeof(int64_t));
    if (!n->keys) {
        free(n);
        return NULL;
    }
    if (!leaf) {
        n->children = (Node **)calloc((size_t)cap, sizeof(Node *));
        if (!n->children) {
            free(n->keys);
            free(n);
            return NULL;
        }
    }
    return n;
}

static void node_free(Node *n) {
    if (!n) return;
    if (!n->leaf) {
        int i;
        for (i = 0; i < n->nc; i++) node_free(n->children[i]);
    }
    free(n->keys);
    free(n->children);
    free(n);
}

static void node_free_shallow(Node *n) {
    if (!n) return;
    free(n->keys);
    free(n->children);
    free(n);
}

BTree *bt_new(int t) {
    BTree *bt;
    if (t < 2 || t > 1000000) return NULL;
    bt = (BTree *)calloc(1, sizeof(BTree));
    if (!bt) return NULL;
    bt->t = t;
    bt->cap = 2 * t;
    bt->root = NULL;
    return bt;
}

void bt_free(BTree *bt) {
    if (!bt) return;
    node_free(bt->root);
    free(bt);
}

int bt_contains(BTree *bt, int64_t key) {
    Node *node;
    if (!bt) return 0;
    node = bt->root;
    while (node) {
        int i = 0;
        while (i < node->n && key > node->keys[i]) i++;
        if (i < node->n && node->keys[i] == key) return 1;
        if (node->leaf) return 0;
        node = node->children[i];
    }
    return 0;
}

/* 0 when there is no memory for the new node: nothing is changed then. */
static int split_child(BTree *bt, Node *parent, int i) {
    int t = bt->t;
    Node *y = parent->children[i];
    Node *z = node_new(y->leaf, bt->cap);
    int mid = t - 1;
    int64_t median = y->keys[mid];
    int zkeys = y->n - (mid + 1);
    if (!z) return 0;
    if (zkeys < 0) zkeys = 0;
    memcpy(z->keys, y->keys + mid + 1, (size_t)zkeys * sizeof(int64_t));
    z->n = zkeys;
    y->n = mid;
    if (!y->leaf) {
        int zc = y->nc - t;
        if (zc < 0) zc = 0;
        memcpy(z->children, y->children + t, (size_t)zc * sizeof(Node *));
        z->nc = zc;
        y->nc = t;
    }
    memmove(parent->keys + i + 1, parent->keys + i,
            (size_t)(parent->n - i) * sizeof(int64_t));
    parent->keys[i] = median;
    parent->n++;
    memmove(parent->children + i + 2, parent->children + i + 1,
            (size_t)(parent->nc - (i + 1)) * sizeof(Node *));
    parent->children[i + 1] = z;
    parent->nc++;
    return 1;
}

static int insert_nonfull(BTree *bt, Node *node, int64_t key) {
    int t = bt->t;
    int i;
    if (node->leaf) {
        i = node->n - 1;
        node->keys[node->n] = 0;
        node->n++;
        while (i >= 0 && key < node->keys[i]) {
            node->keys[i + 1] = node->keys[i];
            i--;
        }
        node->keys[i + 1] = key;
        return 1;
    }
    i = node->n - 1;
    while (i >= 0 && key < node->keys[i]) i--;
    i++;
    if (node->children[i]->n == 2 * t - 1) {
        if (!split_child(bt, node, i)) return 0;
        if (key > node->keys[i]) i++;
    }
    return insert_nonfull(bt, node->children[i], key);
}

int bt_insert(BTree *bt, int64_t key) {
    if (!bt) return 0;
    if (bt_contains(bt, key)) return 0;
    if (!bt->root) {
        bt->root = node_new(1, bt->cap);
        if (!bt->root) return -1;
        bt->root->keys[0] = key;
        bt->root->n = 1;
        return 1;
    }
    if (bt->root->n == 2 * bt->t - 1) {
        Node *nr = node_new(0, bt->cap);
        if (!nr) return -1;
        nr->children[0] = bt->root;
        nr->nc = 1;
        if (!split_child(bt, nr, 0)) {
            node_free_shallow(nr);
            return -1;
        }
        bt->root = nr;
    }
    return insert_nonfull(bt, bt->root, key) ? 1 : -1;
}

static int64_t min_key(Node *node) {
    while (!node->leaf) node = node->children[0];
    return node->keys[0];
}

static int64_t max_key(Node *node) {
    while (!node->leaf) node = node->children[node->nc - 1];
    return node->keys[node->n - 1];
}

static void remove_from_leaf(Node *node, int idx) {
    memmove(node->keys + idx, node->keys + idx + 1,
            (size_t)(node->n - idx - 1) * sizeof(int64_t));
    node->n--;
}

static void delete_nonroot(BTree *bt, Node *node, int64_t key);

static void merge(BTree *bt, Node *parent, int i) {
    Node *child = parent->children[i];
    Node *right = parent->children[i + 1];
    (void)bt;
    child->keys[child->n++] = parent->keys[i];
    if (right->n > 0) {
        memcpy(child->keys + child->n, right->keys,
               (size_t)right->n * sizeof(int64_t));
        child->n += right->n;
    }
    if (!child->leaf) {
        if (right->nc > 0) {
            memcpy(child->children + child->nc, right->children,
                   (size_t)right->nc * sizeof(Node *));
            child->nc += right->nc;
        }
    }
    memmove(parent->keys + i, parent->keys + i + 1,
            (size_t)(parent->n - (i + 1)) * sizeof(int64_t));
    parent->n--;
    memmove(parent->children + i + 1, parent->children + i + 2,
            (size_t)(parent->nc - (i + 2)) * sizeof(Node *));
    parent->nc--;
    node_free_shallow(right);
}

static void borrow_from_prev(BTree *bt, Node *parent, int i) {
    Node *child = parent->children[i];
    Node *prev = parent->children[i - 1];
    (void)bt;
    memmove(child->keys + 1, child->keys,
            (size_t)child->n * sizeof(int64_t));
    child->keys[0] = parent->keys[i - 1];
    child->n++;
    parent->keys[i - 1] = prev->keys[prev->n - 1];
    prev->n--;
    if (!prev->leaf) {
        memmove(child->children + 1, child->children,
                (size_t)child->nc * sizeof(Node *));
        child->children[0] = prev->children[prev->nc - 1];
        child->nc++;
        prev->nc--;
    }
}

static void borrow_from_next(BTree *bt, Node *parent, int i) {
    Node *child = parent->children[i];
    Node *nxt = parent->children[i + 1];
    (void)bt;
    child->keys[child->n++] = parent->keys[i];
    parent->keys[i] = nxt->keys[0];
    memmove(nxt->keys, nxt->keys + 1,
            (size_t)(nxt->n - 1) * sizeof(int64_t));
    nxt->n--;
    if (!nxt->leaf) {
        child->children[child->nc++] = nxt->children[0];
        memmove(nxt->children, nxt->children + 1,
                (size_t)(nxt->nc - 1) * sizeof(Node *));
        nxt->nc--;
    }
}

static void ensure_child(BTree *bt, Node *parent, int i) {
    int t = bt->t;
    if (parent->children[i]->n >= t) return;
    if (i > 0 && parent->children[i - 1]->n >= t) {
        borrow_from_prev(bt, parent, i);
    } else if (i + 1 < parent->nc && parent->children[i + 1]->n >= t) {
        borrow_from_next(bt, parent, i);
    } else if (i > 0) {
        merge(bt, parent, i - 1);
    } else {
        merge(bt, parent, i);
    }
}

static void remove_from_internal(BTree *bt, Node *node, int idx) {
    int t = bt->t;
    int64_t key = node->keys[idx];
    Node *left = node->children[idx];
    Node *right = node->children[idx + 1];
    if (left->n >= t) {
        int64_t pred = max_key(left);
        node->keys[idx] = pred;
        delete_nonroot(bt, left, pred);
    } else if (right->n >= t) {
        int64_t succ = min_key(right);
        node->keys[idx] = succ;
        delete_nonroot(bt, right, succ);
    } else {
        merge(bt, node, idx);
        delete_nonroot(bt, node->children[idx], key);
    }
}

static void delete_nonroot(BTree *bt, Node *node, int64_t key) {
    int t = bt->t;
    int i = 0;
    while (i < node->n && key > node->keys[i]) i++;
    if (i < node->n && node->keys[i] == key) {
        if (node->leaf) {
            remove_from_leaf(node, i);
        } else {
            remove_from_internal(bt, node, i);
        }
        return;
    }
    if (node->leaf) return;
    if (node->children[i]->n == t - 1) {
        ensure_child(bt, node, i);
        i = 0;
        while (i < node->n && key > node->keys[i]) i++;
        if (i < node->n && node->keys[i] == key) {
            remove_from_internal(bt, node, i);
            return;
        }
    }
    delete_nonroot(bt, node->children[i], key);
}

void bt_delete(BTree *bt, int64_t key) {
    if (!bt || !bt->root || !bt_contains(bt, key)) return;
    delete_nonroot(bt, bt->root, key);
    if (bt->root->n == 0) {
        if (bt->root->leaf) {
            node_free(bt->root);
            bt->root = NULL;
        } else {
            Node *nr = bt->root->children[0];
            node_free_shallow(bt->root);
            bt->root = nr;
        }
    }
}

int bt_height(BTree *bt) {
    int h = 0;
    Node *node;
    if (!bt) return 0;
    node = bt->root;
    while (node) {
        h++;
        if (node->leaf) break;
        node = node->children[0];
    }
    return h;
}

static int validate_node(Node *node, const int64_t *lo, const int64_t *hi,
                         int depth, int is_root, int t, int *leaf_depth) {
    int i;
    if (node->n > 2 * t - 1) return 0;
    for (i = 1; i < node->n; i++) {
        if (node->keys[i - 1] >= node->keys[i]) return 0;
    }
    if (lo && node->n > 0 && node->keys[0] <= *lo) return 0;
    if (hi && node->n > 0 && node->keys[node->n - 1] >= *hi) return 0;
    if (is_root) {
        if (node->n < 1) return 0;
    } else if (node->n < t - 1) {
        return 0;
    }
    if (node->leaf) {
        if (node->nc != 0) return 0;
        if (*leaf_depth == 0) {
            *leaf_depth = depth;
        } else if (*leaf_depth != depth) {
            return 0;
        }
        return 1;
    }
    if (node->nc != node->n + 1) return 0;
    for (i = 0; i <= node->n; i++) {
        const int64_t *clo = (i == 0) ? lo : &node->keys[i - 1];
        const int64_t *chi = (i == node->n) ? hi : &node->keys[i];
        if (!validate_node(node->children[i], clo, chi, depth + 1, 0, t,
                           leaf_depth)) {
            return 0;
        }
    }
    return 1;
}

int bt_validate(BTree *bt) {
    int leaf_depth = 0;
    if (!bt) return 0;
    if (!bt->root) return 1;
    return validate_node(bt->root, NULL, NULL, 1, 1, bt->t, &leaf_depth);
}

/* ---- JSON text builders for the ctypes adapter ----------------------- */

typedef struct SBuf {
    char *s;
    size_t len;
    size_t cap;
} SBuf;

static void sb_init(SBuf *b) {
    b->cap = 128;
    b->len = 0;
    b->s = (char *)malloc(b->cap);
    if (b->s) b->s[0] = '\0';
}

static void sb_reserve(SBuf *b, size_t extra) {
    if (!b->s) return;
    if (b->len + extra + 1 > b->cap) {
        size_t nc = b->cap ? b->cap : 128;
        while (nc < b->len + extra + 1) nc *= 2;
        char *ns = (char *)realloc(b->s, nc);
        if (!ns) {
            free(b->s);
            b->s = NULL;
            return;
        }
        b->s = ns;
        b->cap = nc;
    }
}

static void sb_putc(SBuf *b, char c) {
    sb_reserve(b, 1);
    if (!b->s) return;
    b->s[b->len++] = c;
    b->s[b->len] = '\0';
}

static void sb_puts(SBuf *b, const char *s) {
    size_t n = strlen(s);
    sb_reserve(b, n);
    if (!b->s) return;
    memcpy(b->s + b->len, s, n);
    b->len += n;
    b->s[b->len] = '\0';
}

static void sb_key(SBuf *b, int64_t k, int *first) {
    char tmp[48];
    if (!*first) sb_putc(b, ',');
    *first = 0;
    snprintf(tmp, sizeof(tmp), "%lld", (long long)k);
    sb_puts(b, tmp);
}

static void inorder_json(SBuf *b, Node *n, int *first) {
    int i;
    if (!n) return;
    if (n->leaf) {
        for (i = 0; i < n->n; i++) sb_key(b, n->keys[i], first);
        return;
    }
    for (i = 0; i < n->n; i++) {
        inorder_json(b, n->children[i], first);
        sb_key(b, n->keys[i], first);
    }
    inorder_json(b, n->children[n->n], first);
}

char *bt_keys_json(BTree *bt) {
    SBuf b;
    int first = 1;
    sb_init(&b);
    sb_putc(&b, '[');
    if (bt && bt->root) inorder_json(&b, bt->root, &first);
    sb_putc(&b, ']');
    return b.s;
}

char *bt_levels_json(BTree *bt) {
    SBuf b;
    Node **cur = NULL;
    int curn = 0, ccap = 0;
    int first_level = 1;
    if (!bt || !bt->root) {
        char *empty = (char *)malloc(3);
        if (!empty) return NULL;
        memcpy(empty, "[]", 3);
        return empty;
    }
    sb_init(&b);
    ccap = 8;
    cur = (Node **)malloc((size_t)ccap * sizeof(Node *));
    if (!cur) {
        free(b.s);
        return NULL;
    }
    cur[0] = bt->root;
    curn = 1;
    sb_putc(&b, '[');
    while (curn > 0) {
        int i, first_node = 1;
        Node **nxt = NULL;
        int nxtn = 0, nxtcap = 0;
        if (!first_level) sb_putc(&b, ',');
        first_level = 0;
        sb_putc(&b, '[');
        for (i = 0; i < curn; i++) {
            Node *n = cur[i];
            int j, first_key = 1;
            if (!first_node) sb_putc(&b, ',');
            first_node = 0;
            sb_putc(&b, '[');
            for (j = 0; j < n->n; j++) sb_key(&b, n->keys[j], &first_key);
            sb_putc(&b, ']');
            if (!n->leaf) {
                int k;
                if (nxtn + n->nc > nxtcap) {
                    int nc2 = nxtcap ? nxtcap : 8;
                    while (nc2 < nxtn + n->nc) nc2 *= 2;
                    Node **tmp = (Node **)realloc(nxt, (size_t)nc2 * sizeof(Node *));
                    if (!tmp) {
                        free(nxt);
                        free(cur);
                        free(b.s);
                        return NULL;
                    }
                    nxt = tmp;
                    nxtcap = nc2;
                }
                for (k = 0; k < n->nc; k++) nxt[nxtn++] = n->children[k];
            }
        }
        sb_putc(&b, ']');
        free(cur);
        cur = nxt;
        curn = nxtn;
        ccap = nxtcap;
    }
    free(cur);
    sb_putc(&b, ']');
    return b.s;
}

void bt_free_text(char *text) {
    free(text);
}
