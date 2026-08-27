"""CycleWheel mark — antialiased six-slice ring on navy."""
from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / 'assets'

NAVY = (7, 16, 28, 255)
HUB = (11, 21, 34, 255)
GAP = (7, 16, 28, 255)
SLICES = [
    (242, 107, 44, 255),
    (42, 155, 143, 255),
    (230, 179, 37, 255),
    (107, 79, 224, 255),
    (59, 111, 224, 255),
    (90, 61, 168, 255),
]
ORANGE = (242, 107, 44, 255)


def _png(path: Path, pixels: list[list[tuple[int, int, int, int]]]) -> None:
    h = len(pixels)
    w = len(pixels[0])
    raw = b''.join(b'\x00' + b''.join(struct.pack('BBBB', *px) for px in row) for row in pixels)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', ihdr) + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def _downsample(src: list[list[tuple[int, int, int, int]]], factor: int) -> list[list[tuple[int, int, int, int]]]:
    h = len(src) // factor
    w = len(src[0]) // factor
    out = []
    f2 = factor * factor
    for y in range(h):
        row = []
        for x in range(w):
            r = g = b = a = 0
            for dy in range(factor):
                for dx in range(factor):
                    px = src[y * factor + dy][x * factor + dx]
                    r += px[0]
                    g += px[1]
                    b += px[2]
                    a += px[3]
            row.append((r // f2, g // f2, b // f2, a // f2))
        out.append(row)
    return out


def _paint(size: int, pad: int, transparent: bool) -> list[list[tuple[int, int, int, int]]]:
    canvas = size + pad * 2
    empty = (0, 0, 0, 0) if transparent else NAVY
    cx = cy = canvas / 2
    r_out = size * 0.46
    r_in = r_out * 0.42
    r_hub = r_in * 0.72
    gap = 0.028
    img = [[empty for _ in range(canvas)] for _ in range(canvas)]
    for y in range(canvas):
        for x in range(canvas):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            dist = math.hypot(dx, dy)
            if dist > r_out:
                continue
            if dist < r_hub:
                img[y][x] = HUB if not transparent else empty
                continue
            if dist < r_in:
                img[y][x] = HUB
                continue
            ang = math.atan2(dy, dx)
            if ang < -math.pi / 2:
                ang += math.pi * 2
            ang += math.pi / 2
            span = (math.pi * 2) / 6
            idx = int(ang / span) % 6
            local = ang - idx * span
            if local < gap or local > span - gap:
                img[y][x] = GAP if not transparent else empty
                continue
            img[y][x] = SLICES[idx]
            if dist > r_out - 3:
                t = (r_out - dist) / 3
                src = img[y][x]
                bg = empty if transparent else NAVY
                img[y][x] = tuple(int(src[i] * t + bg[i] * (1 - t)) for i in range(4))  # type: ignore[assignment]
    # orange hub ring
    for y in range(canvas):
        for x in range(canvas):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            dist = math.hypot(dx, dy)
            if abs(dist - r_in) < 2.2:
                img[y][x] = ORANGE
    return img


def render(size: int, pad: int = 0, transparent: bool = False, aa: int = 3) -> list[list[tuple[int, int, int, int]]]:
    hi = _paint(size * aa, pad * aa, transparent)
    return _downsample(hi, aa)


def main() -> None:
    ASSETS.mkdir(exist_ok=True)
    _png(ASSETS / 'logo.png', render(1024, pad=0, transparent=False))
    _png(ASSETS / 'logo_padded.png', render(1024, pad=96, transparent=False))
    _png(ASSETS / 'icon_foreground.png', render(1024, pad=80, transparent=True))
    print('wrote', ASSETS / 'logo.png')


if __name__ == '__main__':
    main()
