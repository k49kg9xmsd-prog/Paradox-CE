"""Compact literal blocks and 16-bit backward copies, independently per image."""


def pack(data):
    out = bytearray()
    prev = {}
    raw = bytearray()

    def flush():
        if raw:
            out.append(len(raw))
            out.extend(raw)
            raw.clear()

    i = 0
    while i < len(data):
        n = 0
        for pos in reversed(prev.get(data[i : i + 3], [])[-64:]):
            j = 3
            while j < 130 and i + j < len(data) and data[pos + j] == data[i + j]:
                j += 1
            if j > n:
                n = j
                best = pos
            if n >= 130:
                break
        if n < 4:
            raw.append(data[i])
            n = 1
            if len(raw) == 127:
                flush()
        else:
            flush()
            out.append(n + 125)
            out.extend((i - best).to_bytes(2, "little"))
        for k in range(i, i + n):
            prev.setdefault(data[k : k + 3], []).append(k)
        i += n
    flush()
    return out + b"\0"
