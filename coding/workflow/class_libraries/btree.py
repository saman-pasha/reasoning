# btree.py -- reasoning-owned Python class library for B-tree contracts.
# Carried by bugyguard's class-kernel path; the model is not asked for code.


class _Node:
    __slots__ = ('keys', 'children', 'leaf')

    def __init__(self, leaf=True):
        self.keys = []
        self.children = []
        self.leaf = leaf


class BTree:
    def __init__(self, t=2):
        if t < 2:
            raise ValueError('minimum degree must be at least 2')
        self.t = t
        self.root = None

    # ---- search ---------------------------------------------------------
    def contains(self, key):
        node = self.root
        while node is not None:
            i = 0
            while i < len(node.keys) and key > node.keys[i]:
                i += 1
            if i < len(node.keys) and node.keys[i] == key:
                return True
            if node.leaf:
                return False
            node = node.children[i]
        return False

    def _find_node(self, key):
        node = self.root
        while node is not None:
            i = 0
            while i < len(node.keys) and key > node.keys[i]:
                i += 1
            if i < len(node.keys) and node.keys[i] == key:
                return node, i
            if node.leaf:
                return None
            node = node.children[i]
        return None

    # ---- insertion ------------------------------------------------------
    def _split_child(self, parent, i):
        t = self.t
        y = parent.children[i]
        z = _Node(y.leaf)
        mid = t - 1
        median = y.keys[mid]
        z.keys = y.keys[mid + 1:]
        y.keys = y.keys[:mid]
        if not y.leaf:
            z.children = y.children[t:]
            y.children = y.children[:t]
        parent.keys.insert(i, median)
        parent.children.insert(i + 1, z)

    def _insert_nonfull(self, node, key):
        i = len(node.keys) - 1
        if node.leaf:
            node.keys.append(None)
            while i >= 0 and key < node.keys[i]:
                node.keys[i + 1] = node.keys[i]
                i -= 1
            node.keys[i + 1] = key
            return
        while i >= 0 and key < node.keys[i]:
            i -= 1
        i += 1
        if len(node.children[i].keys) == 2 * self.t - 1:
            self._split_child(node, i)
            if key > node.keys[i]:
                i += 1
        self._insert_nonfull(node.children[i], key)

    def insert(self, key):
        if self.contains(key):
            return
        if self.root is None:
            self.root = _Node(True)
            self.root.keys = [key]
            return
        if len(self.root.keys) == 2 * self.t - 1:
            new_root = _Node(False)
            new_root.children = [self.root]
            self._split_child(new_root, 0)
            self.root = new_root
        self._insert_nonfull(self.root, key)

    # ---- deletion -------------------------------------------------------
    def _merge(self, parent, i):
        t = self.t
        child = parent.children[i]
        right = parent.children[i + 1]
        child.keys.append(parent.keys.pop(i))
        child.keys.extend(right.keys)
        if not child.leaf:
            child.children.extend(right.children)
        parent.children.pop(i + 1)

    def _borrow_from_prev(self, parent, i):
        child = parent.children[i]
        prev = parent.children[i - 1]
        child.keys.insert(0, parent.keys[i - 1])
        parent.keys[i - 1] = prev.keys.pop()
        if not prev.leaf:
            child.children.insert(0, prev.children.pop())

    def _borrow_from_next(self, parent, i):
        child = parent.children[i]
        nxt = parent.children[i + 1]
        child.keys.append(parent.keys[i])
        parent.keys[i] = nxt.keys.pop(0)
        if not nxt.leaf:
            child.children.append(nxt.children.pop(0))

    def _ensure_child(self, parent, i):
        t = self.t
        if len(parent.children[i].keys) >= t:
            return
        if i > 0 and len(parent.children[i - 1].keys) >= t:
            self._borrow_from_prev(parent, i)
        elif i + 1 < len(parent.children) and len(parent.children[i + 1].keys) >= t:
            self._borrow_from_next(parent, i)
        elif i > 0:
            self._merge(parent, i - 1)
        else:
            self._merge(parent, i)

    def _remove_from_leaf(self, node, idx):
        node.keys.pop(idx)

    def _remove_from_internal(self, node, idx):
        t = self.t
        key = node.keys[idx]
        left = node.children[idx]
        right = node.children[idx + 1]
        if len(left.keys) >= t:
            pred = self._max_key(left)
            node.keys[idx] = pred
            self._delete_nonroot(left, pred)
        elif len(right.keys) >= t:
            succ = self._min_key(right)
            node.keys[idx] = succ
            self._delete_nonroot(right, succ)
        else:
            self._merge(node, idx)
            self._delete_nonroot(node.children[idx], key)

    def _min_key(self, node):
        while not node.leaf:
            node = node.children[0]
        return node.keys[0]

    def _max_key(self, node):
        while not node.leaf:
            node = node.children[-1]
        return node.keys[-1]

    def _delete_nonroot(self, node, key):
        t = self.t
        i = 0
        while i < len(node.keys) and key > node.keys[i]:
            i += 1
        if i < len(node.keys) and node.keys[i] == key:
            if node.leaf:
                self._remove_from_leaf(node, i)
            else:
                self._remove_from_internal(node, i)
            return
        if node.leaf:
            return
        if len(node.children[i].keys) == t - 1:
            self._ensure_child(node, i)
            i = 0
            while i < len(node.keys) and key > node.keys[i]:
                i += 1
            if i < len(node.keys) and node.keys[i] == key:
                self._remove_from_internal(node, i)
                return
        self._delete_nonroot(node.children[i], key)

    def delete(self, key):
        if self.root is None or not self.contains(key):
            return
        self._delete_nonroot(self.root, key)
        if len(self.root.keys) == 0:
            if self.root.leaf:
                self.root = None
            else:
                self.root = self.root.children[0]

    # ---- observation ----------------------------------------------------
    def keys(self):
        out = []
        def walk(node):
            if node is None:
                return
            if node.leaf:
                out.extend(node.keys)
                return
            for i, k in enumerate(node.keys):
                walk(node.children[i])
                out.append(k)
            walk(node.children[-1])
        walk(self.root)
        return out

    def height(self):
        h = 0
        node = self.root
        while node is not None:
            h += 1
            if node.leaf:
                break
            node = node.children[0]
        return h

    def to_levels(self):
        if self.root is None:
            return []
        levels = []
        cur = [self.root]
        while cur:
            levels.append([list(n.keys) for n in cur])
            nxt = []
            for n in cur:
                if not n.leaf:
                    nxt.extend(n.children)
            cur = nxt
        return levels

    def validate(self):
        if self.root is None:
            return True
        t = self.t
        leaf_depths = set()

        def check(node, lo, hi, depth, is_root):
            ks = node.keys
            if any(ks[i] >= ks[i + 1] for i in range(len(ks) - 1)):
                return False
            if lo is not None and ks and ks[0] <= lo:
                return False
            if hi is not None and ks and ks[-1] >= hi:
                return False
            if len(ks) > 2 * t - 1:
                return False
            if is_root:
                if len(ks) < 1:
                    return False
            elif len(ks) < t - 1:
                return False
            if node.leaf:
                leaf_depths.add(depth)
                return len(node.children) == 0
            if len(node.children) != len(ks) + 1:
                return False
            for i, child in enumerate(node.children):
                clo = lo if i == 0 else ks[i - 1]
                chi = hi if i == len(ks) else ks[i]
                if not check(child, clo, chi, depth + 1, False):
                    return False
            return True

        if not check(self.root, None, None, 1, True):
            return False
        return len(leaf_depths) == 1
