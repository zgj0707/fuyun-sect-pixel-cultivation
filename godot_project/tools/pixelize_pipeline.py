import os
import sys
import glob
from collections import deque
import numpy as np
from PIL import Image
import cv2

# 40色中式水墨仙侠限定调色板 (墨玄、松烟、宣纸、山青、青玉、朱砂、描金、雪白等)
INK_PALETTE_HEX = [
    "#14171a", "#1c2023", "#262b2f", "#33393e", "#454c52", "#596268", "#717b82", "#8d979e",
    "#aeb7bd", "#cfd5d8", "#e8dfd0", "#f3ede2", "#d8cbb2", "#bfa989", "#9e8869", "#786349",
    "#574532", "#3b2e22", "#28423c", "#34594f", "#457366", "#5a8f80", "#76ad9d", "#9cc7b9",
    "#2c414d", "#3e5b6b", "#54798c", "#749aab", "#9ec2cf", "#692823", "#8c332b", "#a83c32",
    "#c9574b", "#e38478", "#8f6a2e", "#b5893d", "#c89e54", "#e0bc75", "#f0d79c", "#ecd0b4",
]


def hex_to_rgb(h: str):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


PALETTE_RGB = np.array([hex_to_rgb(h) for h in INK_PALETTE_HEX], dtype=np.float32)

BAYER_4X4 = (np.array([
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
], dtype=np.float32) / 16.0 - 0.5) * 14.0


def quantize_to_palette(rgb: np.ndarray, alpha: np.ndarray | None = None, dither: bool = True, n_colors: int = 40) -> np.ndarray:
    h, w, _ = rgb.shape
    pal = PALETTE_RGB[:min(n_colors, len(PALETTE_RGB))]
    work = rgb.astype(np.float32)
    if dither:
        bx = np.tile(BAYER_4X4, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
        work = np.clip(work + bx, 0, 255)
    flat = work.reshape(-1, 3)
    dists = np.sum((flat[:, None, :] - pal[None, :, :]) ** 2, axis=2)
    idx = np.argmin(dists, axis=1)
    q = pal[idx].reshape(h, w, 3).astype(np.uint8)
    if alpha is not None:
        return np.dstack([q, alpha])
    return q


def remove_light_bg_flood(rgba: np.ndarray, tol: int = 38) -> np.ndarray:
    """从四角洪泛抠除纯白/浅灰背景，保护角色内部浅色衣物。"""
    h, w, _ = rgba.shape
    rgb = rgba[:, :, :3].astype(np.int16)
    alpha = rgba[:, :, 3].copy()

    # 采样四角平均背景色
    corners = [rgb[0, 0], rgb[0, w - 1], rgb[h - 1, 0], rgb[h - 1, w - 1]]
    bg = np.mean(corners, axis=0)

    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for sx, sy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        q.append((sy, sx))
        visited[sy, sx] = True

    while q:
        y, x = q.popleft()
        pix = rgb[y, x]
        diff = np.max(np.abs(pix - bg))
        is_white_like = (pix[0] > 228 and pix[1] > 228 and pix[2] > 228)
        if diff <= tol or is_white_like:
            alpha[y, x] = 0
            for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))

    out = rgba.copy()
    out[:, :, 3] = alpha
    return out


def trim_and_pad_square(rgba: np.ndarray, target_size: int, pad: int = 2) -> np.ndarray:
    alpha = rgba[:, :, 3]
    ys, xs = np.where(alpha > 24)
    if len(xs) == 0 or len(ys) == 0:
        return cv2.resize(rgba, (target_size, target_size), interpolation=cv2.INTER_AREA)

    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop = rgba[y0:y1, x0:x1]

    ch, cw = crop.shape[:2]
    avail = target_size - pad * 2
    scale = min(avail / float(cw), avail / float(ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))

    # 先缩小到目标像素尺寸（使用 INTER_AREA 避免噪点，再二值化 alpha）
    resized = cv2.resize(crop, (nw, nh), interpolation=cv2.INTER_AREA)
    canvas = np.zeros((target_size, target_size, 4), dtype=np.uint8)
    ox = (target_size - nw) // 2
    oy = target_size - pad - nh  # 贴近底边站立
    canvas[oy:oy + nh, ox:ox + nw] = resized
    # 硬像素 alpha 二值化 + 清除孤立 1px 悬浮杂点
    alpha_bin = np.where(canvas[:, :, 3] >= 120, 255, 0).astype(np.uint8)
    num_labels, labels, stats, _ = cv2.connectedComponentsWithStats(alpha_bin, connectivity=8)
    for lbl in range(1, num_labels):
        if stats[lbl, cv2.CC_STAT_AREA] <= 2:
            alpha_bin[labels == lbl] = 0
    canvas[:, :, 3] = alpha_bin
    return canvas


def add_ink_outline(rgba: np.ndarray, outline_hex: str = "#181b1e") -> np.ndarray:
    h, w, _ = rgba.shape
    a = rgba[:, :, 3]
    out = rgba.copy()
    oc = np.array(list(hex_to_rgb(outline_hex)) + [255], dtype=np.uint8)
    for y in range(h):
        for x in range(w):
            if a[y, x] > 0:
                continue
            for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and a[ny, nx] > 0:
                    out[y, x] = oc
                    break
    return out


def process_bg(src_path: str, dst_path: str, w: int = 384, h: int = 216) -> None:
    img = Image.open(src_path).convert("RGB")
    arr = np.array(img)
    smooth = cv2.bilateralFilter(arr, 7, 45, 45)
    small = cv2.resize(smooth, (w, h), interpolation=cv2.INTER_AREA)
    q = quantize_to_palette(small, None, dither=True, n_colors=40)
    Image.fromarray(q, mode="RGB").save(dst_path)


def process_character(src_path: str, dst_path: str, size: int, n_colors: int = 28) -> None:
    img = Image.open(src_path).convert("RGBA")
    arr = np.array(img)
    has_alpha = float(np.mean(arr[:, :, 3] < 20)) > 0.12
    cut = arr if has_alpha else remove_light_bg_flood(arr, tol=36)
    boxed = trim_and_pad_square(cut, size, pad=2 if size <= 48 else 4)
    q = quantize_to_palette(boxed[:, :, :3], boxed[:, :, 3], dither=False, n_colors=n_colors)
    outlined = add_ink_outline(q, "#181b1e")
    Image.fromarray(outlined, mode="RGBA").save(dst_path)


def main():
    raw_dir = sys.argv[1] if len(sys.argv) > 1 else r"e:\aigc\xiangsu\godot_project\assets\raw"
    out_dir = sys.argv[2] if len(sys.argv) > 2 else r"e:\aigc\xiangsu\godot_project\assets\pixel"
    os.makedirs(out_dir, exist_ok=True)

    # 同名时 .png 优先于 .jpg
    by_name: dict[str, str] = {}
    for ext in ("*.jpg", "*.png"):
        for f in sorted(glob.glob(os.path.join(raw_dir, ext))):
            by_name[os.path.splitext(os.path.basename(f))[0]] = f

    for name, f in sorted(by_name.items()):
        dst = os.path.join(out_dir, name + ".png")
        if name == "world_map_scroll":
            process_bg(f, dst, 900, 550)
        elif name == "battle_arena_ink":
            process_bg(f, dst, 640, 360)
        elif name.startswith("bg_"):
            process_bg(f, dst, 384, 216)
        elif name.startswith("city_"):
            process_bg(f, dst, 360, 140)
        elif name.startswith("portrait_"):
            process_character(f, dst, 160, 32)
        elif name.startswith("map_"):
            process_character(f, dst, 64, 28)
        elif name in ("unit_wyrm", "unit_tiger_boss"):
            process_character(f, dst, 64, 24)
        elif name.startswith("unit_"):
            process_character(f, dst, 32, 22)
        elif name.startswith("ui_"):
            continue
        elif name.startswith("icon_skill_"):
            process_character(f, dst, 32, 40)
        elif name.startswith("icon_"):
            process_character(f, dst, 24, 40)
        else:
            process_character(f, dst, 32, 24)
        print("PIXELIZED:", dst)


if __name__ == "__main__":
    main()
