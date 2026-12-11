import os
import math
import numpy as np
from PIL import Image, ImageDraw
import cv2

OUT_DIR = r"e:\aigc\xiangsu\godot_project\assets\pixel"
os.makedirs(OUT_DIR, exist_ok=True)


def hex_rgb(h: str):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def fbm_noise(h: int, w: int, seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 0.55
    for scale in (16, 32, 64, 128):
        gh, gw = max(2, h // scale + 2), max(2, w // scale + 2)
        grid = rng.random((gh, gw), dtype=np.float32)
        up = cv2.resize(grid, (w, h), interpolation=cv2.INTER_CUBIC)
        acc += up * amp
        amp *= 0.5
    acc = (acc - acc.min()) / max(1e-6, acc.max() - acc.min())
    return acc


# 1. 9-Slice 中式水墨像素 UI 皮肤贴图
def make_ui_panel(filename: str, bg_hex: str, bg2_hex: str, border_outer: str, border_inner: str, corner_hex: str):
    s = 64
    rng = np.random.default_rng(101)
    arr = np.zeros((s, s, 4), dtype=np.uint8)
    c1 = np.array(hex_rgb(bg_hex), dtype=np.int16)
    c2 = np.array(hex_rgb(bg2_hex), dtype=np.int16)
    noise = rng.integers(-2, 3, size=(s, s, 1))
    for y in range(s):
        t = y / float(s - 1)
        row = np.clip((c1 * (1 - t) + c2 * t) + noise[y], 0, 255).astype(np.uint8)
        arr[y, :, :3] = row
        arr[y, :, 3] = 248

    img = Image.fromarray(arr, "RGBA")
    d = ImageDraw.Draw(img)
    # 外层浓墨硬边 + 内层描金/淡墨细线 + 四角回纹角花
    d.rectangle([0, 0, s - 1, s - 1], outline=hex_rgb(border_outer) + (255,), width=2)
    d.rectangle([3, 3, s - 4, s - 4], outline=hex_rgb(border_inner) + (235,), width=1)
    cc = hex_rgb(corner_hex) + (255,)
    for cx, cy, sx, sy in [(2, 2, 1, 1), (s - 3, 2, -1, 1), (2, s - 3, 1, -1), (s - 3, s - 3, -1, -1)]:
        d.line([(cx, cy), (cx + 7 * sx, cy)], fill=cc, width=1)
        d.line([(cx, cy), (cx, cy + 7 * sy)], fill=cc, width=1)
        px0 = min(cx + 3 * sx, cx + 4 * sx)
        py0 = min(cy + 3 * sy, cy + 4 * sy)
        d.rectangle([px0, py0, px0 + 1, py0 + 1], fill=cc)
    img.save(os.path.join(OUT_DIR, filename))


def make_ui_button(filename: str, top_hex: str, bot_hex: str, border_hex: str, accent_hex: str, is_paper: bool = False):
    s = 48
    arr = np.zeros((s, s, 4), dtype=np.uint8)
    c1 = np.array(hex_rgb(top_hex), dtype=np.float32)
    c2 = np.array(hex_rgb(bot_hex), dtype=np.float32)
    rng = np.random.default_rng(77 if is_paper else 33)
    noise = rng.integers(-4, 5, size=(s, s, 1))
    for y in range(s):
        t = y / float(s - 1)
        row = np.clip(c1 * (1 - t) + c2 * t + noise[y], 0, 255).astype(np.uint8)
        arr[y, :, :3] = row
        arr[y, :, 3] = 250
    img = Image.fromarray(arr, "RGBA")
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, s - 1, s - 1], outline=hex_rgb("#16191c") + (255,), width=1)
    d.rectangle([1, 1, s - 2, s - 2], outline=hex_rgb(border_hex) + (255,), width=1)
    d.line([(3, 2), (s - 4, 2)], fill=hex_rgb(accent_hex) + (180,), width=1)
    ac = hex_rgb(accent_hex) + (255,)
    for x, y in [(3, 3), (s - 4, 3), (3, s - 4), (s - 4, s - 4)]:
        d.point((x, y), fill=ac)
    img.save(os.path.join(OUT_DIR, filename))


def make_seal_red():
    s = 48
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    red = hex_rgb("#9e3229") + (245,)
    paper = hex_rgb("#efe6d5") + (240,)
    d.rectangle([2, 2, s - 3, s - 3], fill=red, outline=hex_rgb("#5e1c17") + (255,), width=2)
    d.rectangle([5, 5, s - 6, s - 6], outline=paper, width=1)
    # 篆书“浮云”极简印纹
    for seg in [
        [(12, 12), (20, 12)], [(16, 12), (16, 35)], [(11, 22), (21, 22)],
        [(27, 13), (36, 13)], [(27, 20), (36, 20)], [(31, 13), (31, 35)],
        [(26, 29), (36, 29)], [(26, 29), (26, 35)], [(36, 29), (36, 35)]
    ]:
        d.line(seg, fill=paper, width=2)
    img.save(os.path.join(OUT_DIR, "ui_seal_red.png"))


# 2. 《千里江山》水墨像素九州大地图长卷 (900x550, 游戏内 2x 放大至 1800x1100)
BAYER_4X4 = np.array([
    [0,  8,  2, 10],
    [12, 4, 14,  6],
    [3, 11,  1,  9],
    [15, 7, 13,  5]
], dtype=np.float32) / 16.0 - 0.5


def apply_bayer_quantize(arr: np.ndarray, spread: float = 14.0) -> np.ndarray:
    h, w, _ = arr.shape
    bayer = np.tile(BAYER_4X4, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
    return np.clip(arr + bayer * spread, 0, 255).astype(np.uint8)


def draw_ink_pine(d: ImageDraw.ImageDraw, tx: int, ty: int, scale: float = 1.0, seed_val: int = 0):
    s = scale
    # 地面淡墨投影
    d.ellipse([tx - int(6 * s), ty + int(2 * s), tx + int(6 * s), ty + int(6 * s)], fill=hex_rgb("#263630"))
    # 虬曲树干
    lean = -1 if (seed_val % 2 == 0) else 1
    d.line([(tx, ty + int(4 * s)), (tx + lean, ty - int(3 * s)), (tx, ty - int(7 * s))],
           fill=hex_rgb("#3b2d23"), width=max(1, int(2 * s)))
    # 三层点叶松冠 (深墨底 -> 石绿中层 -> 嫩绿高光)
    clusters = [
        (tx - int(4 * s), ty - int(5 * s), int(5 * s), int(3 * s)),
        (tx + int(4 * s), ty - int(6 * s), int(5 * s), int(3 * s)),
        (tx, ty - int(10 * s), int(6 * s), int(4 * s)),
        (tx - lean * int(2 * s), ty - int(13 * s), int(4 * s), int(3 * s)),
    ]
    for cx, cy, rx, ry in clusters:
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=hex_rgb("#213830"), outline=hex_rgb("#16241f"))
        d.ellipse([cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 2], fill=hex_rgb("#315749"))
        d.ellipse([cx - max(1, rx // 2), cy - ry + 1, cx + max(1, rx // 2), cy], fill=hex_rgb("#487863"))


def make_world_map_scroll():
    w, h = 900, 550
    n1 = fbm_noise(h, w, seed=17)
    n2 = fbm_noise(h, w, seed=89)
    n3 = fbm_noise(h, w, seed=131)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    d_lake_l = np.hypot(xx - 105, yy - 210) + (n1 - 0.5) * 72
    d_lake_r = np.hypot(xx - 790, yy - 240) + (n2 - 0.5) * 80
    d_snow_1 = np.hypot(xx - 220, yy - 72) + (n1 - 0.5) * 60
    d_snow_2 = np.hypot(xx - 680, yy - 80) + (n2 - 0.5) * 65

    # 青绿山水层次: 浅草坡 -> 青绿林地 -> 石青远山脊
    c_plain = np.array(hex_rgb("#51695c"), dtype=np.float32)
    c_meadow = np.array(hex_rgb("#657c68"), dtype=np.float32)
    c_ridge = np.array(hex_rgb("#344b48"), dtype=np.float32)
    c_peak = np.array(hex_rgb("#263839"), dtype=np.float32)

    t1 = np.clip((n1 - 0.25) * 1.6, 0, 1)[:, :, None]
    arr = c_plain * (1 - t1) + c_meadow * t1

    # 山脉皴法等高线
    elev = n1 * 0.65 + n3 * 0.35
    ridge1 = (elev > 0.58) & (elev <= 0.70)
    ridge2 = elev > 0.70
    arr[ridge1] = arr[ridge1] * 0.45 + c_ridge * 0.55
    arr[ridge2] = arr[ridge2] * 0.30 + c_peak * 0.70

    # 雪峰层次（雪白 + 冰蓝阴影 + 灰岩过渡）
    rock_edge = ((d_snow_1 >= 76) & (d_snow_1 < 90)) | ((d_snow_2 >= 84) & (d_snow_2 < 98))
    arr[rock_edge] = np.array(hex_rgb("#7c878a"))
    snow_mid = (d_snow_1 < 76) | (d_snow_2 < 84)
    arr[snow_mid] = np.array(hex_rgb("#cfd5cf"))
    snow_top = (d_snow_1 < 54) | (d_snow_2 < 60)
    arr[snow_top] = np.array(hex_rgb("#ede7da"))

    # 水墨灵湖（岸边沙砾 -> 浅碧 -> 深靛 -> 粼粼水波）
    shore = (d_lake_l < 116) | (d_lake_r < 128)
    arr[shore] = np.array(hex_rgb("#c7ba9c"))
    shallow = (d_lake_l < 104) | (d_lake_r < 115)
    arr[shallow] = np.array(hex_rgb("#5b878e"))
    mid_water = (d_lake_l < 86) | (d_lake_r < 96)
    arr[mid_water] = np.array(hex_rgb("#466c75"))
    deep_water = (d_lake_l < 62) | (d_lake_r < 72)
    arr[deep_water] = np.array(hex_rgb("#325059"))

    wave = (np.sin(yy * 0.42 + n2 * 5.0) > 0.87) & shallow
    arr[wave] = np.array(hex_rgb("#88b3ba"))

    # 宣纸纹理 + Bayer 抖动像素化
    arr = arr + (n2[:, :, None] - 0.5) * 12.0
    arr = apply_bayer_quantize(arr, spread=12.0)
    pil = Image.fromarray(arr, "RGB")
    d = ImageDraw.Draw(pil)

    # 蜿蜒石板古道 (二次贝塞尔平滑路径 + 石板点缀)
    def draw_winding_road(p0, p1, p2, width=7):
        pts = []
        for step in range(28):
            t = step / 27.0
            x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
            y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
            pts.append((x, y))
        d.line(pts, fill=hex_rgb("#5c5140"), width=width + 2)
        d.line(pts, fill=hex_rgb("#9e9074"), width=width)
        for i in range(0, len(pts), 2):
            px, py = int(pts[i][0]), int(pts[i][1])
            d.point((px, py), fill=hex_rgb("#bfb297"))

    draw_winding_road((180, 340), (215, 260), (280, 210), 7)
    draw_winding_road((280, 210), (370, 150), (480, 130), 7)
    draw_winding_road((480, 130), (600, 195), (690, 280), 6)
    draw_winding_road((280, 210), (470, 275), (690, 280), 5)

    # 像素古松群（绕开湖泊与建筑）
    rng = np.random.default_rng(2026)
    settlements = [(280, 210), (480, 130), (180, 340), (690, 280)]
    for i in range(240):
        tx = int(rng.integers(22, w - 22))
        ty = int(rng.integers(24, h - 22))
        if d_lake_l[ty, tx] < 120 or d_lake_r[ty, tx] < 134:
            continue
        if any(math.hypot(tx - sx, ty - sy) < 34 for sx, sy in settlements):
            continue
        draw_ink_pine(d, tx, ty, scale=float(rng.uniform(0.85, 1.25)), seed_val=i)

    # 四座差异化古风据点建筑
    # 1. 浮云山门 (280, 210) - 白玉台基 + 朱檐重殿 + 山门牌坊
    sx, sy = 280, 210
    d.ellipse([sx - 24, sy - 10, sx + 24, sy + 14], fill=hex_rgb("#736b5c"), outline=hex_rgb("#1c2023"))
    d.rectangle([sx - 14, sy - 10, sx + 14, sy + 4], fill=hex_rgb("#e5dac4"), outline=hex_rgb("#1c2023"))
    d.polygon([(sx - 19, sy - 9), (sx, sy - 20), (sx + 19, sy - 9)], fill=hex_rgb("#9e3830"), outline=hex_rgb("#1c2023"))
    d.polygon([(sx - 13, sy - 15), (sx, sy - 25), (sx + 13, sy - 15)], fill=hex_rgb("#b8473d"), outline=hex_rgb("#1c2023"))
    d.rectangle([sx - 3, sy - 3, sx + 3, sy + 4], fill=hex_rgb("#422c22"))
    # 2. 青云坊市 (480, 130) - 歇山屋顶 + 灯笼摊位
    sx, sy = 480, 130
    d.ellipse([sx - 20, sy - 8, sx + 20, sy + 12], fill=hex_rgb("#6e6556"), outline=hex_rgb("#1c2023"))
    d.rectangle([sx - 12, sy - 7, sx + 12, sy + 4], fill=hex_rgb("#d9cbb2"), outline=hex_rgb("#1c2023"))
    d.polygon([(sx - 16, sy - 7), (sx, sy - 17), (sx + 16, sy - 7)], fill=hex_rgb("#3e6b5f"), outline=hex_rgb("#1c2023"))
    d.rectangle([sx - 14, sy - 3, sx - 11, sy], fill=hex_rgb("#e86646"))
    d.rectangle([sx + 11, sy - 3, sx + 14, sy], fill=hex_rgb("#e86646"))
    # 3. 落霞灵镇 (180, 340) - 青瓦长檐 + 暖灯
    sx, sy = 180, 340
    d.ellipse([sx - 19, sy - 8, sx + 19, sy + 11], fill=hex_rgb("#6e6556"), outline=hex_rgb("#1c2023"))
    d.rectangle([sx - 11, sy - 6, sx + 11, sy + 4], fill=hex_rgb("#d4c4a8"), outline=hex_rgb("#1c2023"))
    d.polygon([(sx - 15, sy - 6), (sx, sy - 15), (sx + 15, sy - 6)], fill=hex_rgb("#486575"), outline=hex_rgb("#1c2023"))
    # 4. 霜华仙城 (690, 280) - 雪顶城墙 + 巍峨箭楼
    sx, sy = 690, 280
    d.rectangle([sx - 22, sy - 6, sx + 22, sy + 10], fill=hex_rgb("#8c9296"), outline=hex_rgb("#1c2023"))
    d.rectangle([sx - 12, sy - 14, sx + 12, sy + 2], fill=hex_rgb("#d8d2c5"), outline=hex_rgb("#1c2023"))
    d.polygon([(sx - 16, sy - 13), (sx, sy - 24), (sx + 16, sy - 13)], fill=hex_rgb("#456578"), outline=hex_rgb("#1c2023"))
    d.line([(sx - 13, sy - 15), (sx, sy - 24), (sx + 13, sy - 15)], fill=hex_rgb("#ede7da"), width=2)

    pil.save(os.path.join(OUT_DIR, "world_map_scroll.png"))


# 3. 水墨仙山斗法道场像素背景 (640x360, 游戏内 2x 放大至 1280x720)
def make_battle_arena_ink():
    w, h = 640, 360
    n1 = fbm_noise(h, w, seed=55)
    n2 = fbm_noise(h, w, seed=91)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    arr = np.zeros((h, w, 3), dtype=np.float32)
    # 主体青灰石板道场
    stone_a = np.array(hex_rgb("#5d6d66"), dtype=np.float32)
    stone_b = np.array(hex_rgb("#4e5c56"), dtype=np.float32)
    t = np.clip(n1, 0, 1)[:, :, None]
    arr[:, :] = stone_a * (1 - t) + stone_b * t

    # 顶部远景水墨山岚与云海 (y < 54)
    sky_mask = yy < 54
    sky_grad = np.clip(yy / 54.0, 0, 1)[:, :, None]
    c_sky_top = np.array(hex_rgb("#cfd8d6"), dtype=np.float32)
    c_sky_bot = np.array(hex_rgb("#9fb0b3"), dtype=np.float32)
    arr[sky_mask] = (c_sky_top * (1 - sky_grad) + c_sky_bot * sky_grad)[sky_mask]

    mt_far = (yy >= 18 + (n1 - 0.5) * 18) & sky_mask
    arr[mt_far] = np.array(hex_rgb("#7b8d91"))
    mt_near = (yy >= 30 + (n2 - 0.5) * 16) & sky_mask
    arr[mt_near] = np.array(hex_rgb("#4d5e61"))

    # 交错青石砖缝（横每20px，纵每40px错半块）
    ix = xx.astype(np.int32)
    iy = yy.astype(np.int32)
    row_idx = iy // 20
    shifted_x = ix + (row_idx % 2) * 20
    grout = ((iy % 20 == 0) | (shifted_x % 40 == 0)) & (~sky_mask)
    arr[grout] = arr[grout] * 0.85

    # 石砖高光与风化苔藓
    moss = (n2 > 0.74) & (~sky_mask) & ((yy < 95) | (yy > 280))
    arr[moss] = arr[moss] * 0.72 + np.array(hex_rgb("#375948")) * 0.28

    arr = apply_bayer_quantize(arr, spread=9.0)
    pil = Image.fromarray(arr, "RGB")
    d = ImageDraw.Draw(pil)

    # 山门白玉石栏杆分隔远山与演武场 (y = 52..58)
    d.rectangle([0, 52, w, 58], fill=hex_rgb("#8b9491"), outline=hex_rgb("#2c3336"))
    for px in range(16, w, 48):
        d.rectangle([px - 3, 46, px + 3, 60], fill=hex_rgb("#b0b8b4"), outline=hex_rgb("#2c3336"))

    # 演武场柔和浅石铺道（不抢单位视线）
    d.rectangle([0, 148, w, 212], fill=hex_rgb("#6a776f"))
    for gx in range(0, w, 32):
        d.line([(gx, 148), (gx, 212)], fill=hex_rgb("#58645d"), width=1)
    d.line([(0, 148), (w, 148)], fill=hex_rgb("#434e48"), width=1)
    d.line([(0, 212), (w, 212)], fill=hex_rgb("#434e48"), width=1)

    # 中央淡墨浮雕八卦太极阵纹（低对比度融于石板）
    cx, cy = 320, 180
    ring_dark = hex_rgb("#414f49")
    ring_light = hex_rgb("#73857d")
    d.ellipse([cx - 68, cy - 68, cx + 68, cy + 68], outline=ring_dark, width=2)
    d.ellipse([cx - 56, cy - 56, cx + 56, cy + 56], outline=ring_light, width=1)
    d.ellipse([cx - 24, cy - 24, cx + 24, cy + 24], outline=ring_dark, width=1)
    for ang_deg in range(0, 360, 45):
        rad = math.radians(ang_deg)
        x1, y1 = cx + int(math.cos(rad) * 56), cy + int(math.sin(rad) * 56)
        x2, y2 = cx + int(math.cos(rad) * 68), cy + int(math.sin(rad) * 68)
        d.line([(x1, y1), (x2, y2)], fill=ring_dark, width=1)

    # 四角石灯笼 + 暖灯微光 + 宗门旌旗
    for lx, ly, glow in [(42, 74, "#76d4b3"), (598, 74, "#e06d58"), (42, 312, "#76d4b3"), (598, 312, "#e06d58")]:
        d.ellipse([lx - 10, ly + 2, lx + 10, ly + 10], fill=hex_rgb("#37423d"))
        d.rectangle([lx - 4, ly - 9, lx + 4, ly + 6], fill=hex_rgb("#485254"), outline=hex_rgb("#1c2023"))
        d.polygon([(lx - 7, ly - 9), (lx, ly - 14), (lx + 7, ly - 9)], fill=hex_rgb("#353e40"), outline=hex_rgb("#1c2023"))
        d.rectangle([lx - 2, ly - 5, lx + 2, ly + 1], fill=hex_rgb(glow))

    # 边缘水墨苍松（上下留白处，不遮挡战阵）
    rng = np.random.default_rng(314)
    for i in range(34):
        tx = int(rng.integers(24, w - 24))
        ty = int(rng.choice([rng.integers(64, 88), rng.integers(304, 345)]))
        draw_ink_pine(d, tx, ty, scale=1.35, seed_val=i + 10)

    pil.save(os.path.join(OUT_DIR, "battle_arena_ink.png"))


# 4. 补全剩余精细 32x32 像素角色/妖兽与 24x24 图标
def add_outline(img: Image.Image, color="#181b1e") -> Image.Image:
    arr = np.array(img)
    h, w, _ = arr.shape
    a = arr[:, :, 3]
    out = arr.copy()
    oc = np.array(list(hex_rgb(color)) + [255], dtype=np.uint8)
    for y in range(h):
        for x in range(w):
            if a[y, x] > 0:
                continue
            for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and a[ny, nx] > 0:
                    out[y, x] = oc
                    break
    return Image.fromarray(out, "RGBA")


def draw_cultivator_sprite(filename: str, robe: str, trim: str, hair: str = "#242428",
                           skin: str = "#ecd0b4", weapon: str = "sword", crown: bool = False, beard: bool = False):
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rb = hex_rgb(robe) + (255,)
    rb_d = tuple(max(0, int(c * 0.68)) for c in hex_rgb(robe)) + (255,)
    rb_h = tuple(min(255, int(c * 1.18)) for c in hex_rgb(robe)) + (255,)
    tm = hex_rgb(trim) + (255,)
    hr = hex_rgb(hair) + (255,)
    sk = hex_rgb(skin) + (255,)
    sk_s = tuple(max(0, int(c * 0.85)) for c in hex_rgb(skin)) + (255,)

    # 发髻与玉冠
    d.rectangle([11, 5, 20, 9], fill=hr)
    d.rectangle([13, 2, 18, 5], fill=tm if crown else hr)
    if crown:
        d.point((15, 2), fill=hex_rgb("#fff1c2") + (255,))
        d.point((16, 2), fill=hex_rgb("#fff1c2") + (255,))

    # 面部轮廓与五官
    d.rectangle([11, 8, 20, 14], fill=sk)
    d.rectangle([11, 8, 12, 14], fill=sk_s)
    d.rectangle([11, 7, 20, 9], fill=hr)
    d.rectangle([13, 11, 14, 12], fill=(22, 24, 26, 255))
    d.rectangle([18, 11, 19, 12], fill=(22, 24, 26, 255))
    if beard:
        d.polygon([(12, 13), (19, 13), (17, 19), (14, 19)], fill=hex_rgb("#efeae0") + (255,))

    # 交领广袖道袍（层次光影 + 下摆开衩 + 腰带玉佩）
    d.polygon([(10, 15), (21, 15), (23, 27), (8, 27)], fill=rb)
    d.polygon([(8, 16), (12, 16), (11, 27), (8, 27)], fill=rb_d)
    d.line([(12, 15), (16, 19), (19, 15)], fill=tm, width=1)
    d.rectangle([15, 19, 16, 27], fill=rb_h)
    d.rectangle([9, 20, 22, 21], fill=tm)
    d.rectangle([14, 22, 16, 24], fill=hex_rgb("#76d4b3") + (255,)) # 玉佩

    # 双靴
    d.rectangle([10, 27, 13, 29], fill=(32, 34, 36, 255))
    d.rectangle([18, 27, 21, 29], fill=(32, 34, 36, 255))

    # 精致法器（仙剑带剑穗 / 玄铁重盾带纹 / 符杖带朱砂）
    if weapon in ("sword", "both"):
        d.line([(24, 5), (24, 20)], fill=hex_rgb("#bde8fa") + (255,), width=2)
        d.line([(25, 5), (25, 19)], fill=hex_rgb("#ffffff") + (255,), width=1)
        d.rectangle([22, 20, 26, 21], fill=tm)
        d.rectangle([24, 22, 24, 25], fill=hex_rgb("#c24136") + (255,)) # 剑穗
    if weapon in ("shield", "both"):
        d.polygon([(3, 14), (10, 14), (10, 23), (6, 26), (3, 23)], fill=hex_rgb("#544636") + (255,))
        d.rectangle([5, 16, 8, 22], fill=tm)
        d.point((4, 15), fill=hex_rgb("#d4b475") + (255,))
        d.point((9, 15), fill=hex_rgb("#d4b475") + (255,))
    if weapon == "staff":
        d.line([(6, 6), (6, 28)], fill=hex_rgb("#6e492c") + (255,), width=2)
        d.ellipse([4, 3, 8, 7], fill=hex_rgb("#e86646") + (255,))
        d.point((6, 4), fill=hex_rgb("#fff1b8") + (255,))
        d.rectangle([23, 14, 27, 20], fill=hex_rgb("#efe1b4") + (255,)) # 手持灵符
        d.line([(25, 15), (25, 19)], fill=hex_rgb("#b83930") + (255,), width=1)

    add_outline(img).save(os.path.join(OUT_DIR, filename))


def make_beasts():
    # 嗜血妖狼 32x32（俯冲姿态 + 鬃毛 + 獠牙血目 + 狼尾）
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fur = hex_rgb("#4c5359") + (255,)
    fur_d = hex_rgb("#353a3f") + (255,)
    hi = hex_rgb("#828e99") + (255,)
    # 躯干与鬃毛
    d.polygon([(7, 16), (20, 14), (22, 22), (8, 22)], fill=fur)
    d.polygon([(14, 12), (21, 11), (22, 17), (14, 16)], fill=hi)
    # 狼头与双耳
    d.polygon([(19, 10), (27, 11), (27, 16), (19, 17)], fill=fur)
    d.polygon([(20, 10), (21, 5), (23, 10)], fill=fur_d)
    d.polygon([(24, 10), (25, 5), (26, 10)], fill=fur)
    d.rectangle([24, 12, 25, 13], fill=hex_rgb("#ff4d3d") + (255,)) # 血目
    d.point((26, 16), fill=hex_rgb("#efe6d5") + (255,)) # 獠牙
    # 四肢与狼尾
    d.line([(9, 21), (7, 28)], fill=fur_d, width=2)
    d.line([(13, 21), (12, 28)], fill=fur, width=2)
    d.line([(19, 21), (21, 28)], fill=fur, width=2)
    d.polygon([(2, 13), (8, 16), (6, 19), (2, 16)], fill=hi)
    add_outline(img).save(os.path.join(OUT_DIR, "unit_wolf.png"))

    # 黑水玄蛟 Boss 64x64（盘绕蛟躯 + 鳞甲高光 + 金角须髯 + 背鳍）
    b = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    bd = ImageDraw.Draw(b)
    sc = hex_rgb("#243b45") + (255,)
    sc_h = hex_rgb("#3a5c6b") + (255,)
    bl = hex_rgb("#5a8b99") + (255,)
    gd = hex_rgb("#d4a652") + (255,)
    # 盘绕长尾与身躯
    bd.ellipse([8, 30, 52, 56], fill=sc)
    bd.ellipse([14, 36, 46, 52], fill=bl)
    bd.arc([12, 32, 48, 54], 20, 170, fill=sc_h, width=3)
    # 蛟首与金角
    bd.polygon([(36, 12), (56, 14), (58, 28), (38, 30)], fill=sc)
    bd.polygon([(39, 12), (41, 2), (45, 12)], fill=gd)
    bd.polygon([(49, 13), (53, 3), (55, 14)], fill=gd)
    bd.rectangle([50, 18, 54, 21], fill=hex_rgb("#ff5240") + (255,)) # 妖瞳
    bd.point((51, 19), fill=hex_rgb("#ffe28a") + (255,))
    bd.line([(56, 22), (61, 18)], fill=gd, width=1) # 龙须
    bd.line([(56, 25), (61, 28)], fill=gd, width=1)
    # 背鳍尖刺
    for sx in (14, 22, 30):
        bd.polygon([(sx, 30), (sx + 4, 19), (sx + 8, 30)], fill=bl)
        bd.line([(sx + 4, 19), (sx + 4, 28)], fill=sc_h, width=1)
    add_outline(b).save(os.path.join(OUT_DIR, "unit_wyrm.png"))


def make_icons():
    specs = {
        "icon_jade_sword": lambda d: (d.line([(6, 17), (17, 6)], fill=hex_rgb("#74c9b2") + (255,), width=3), d.rectangle([4, 15, 9, 17], fill=hex_rgb("#c89e54") + (255,))),
        "icon_shield": lambda d: (d.rectangle([6, 4, 17, 18], fill=hex_rgb("#4e615c") + (255,)), d.rectangle([8, 6, 15, 16], fill=hex_rgb("#6ca393") + (255,)), d.rectangle([11, 7, 12, 15], fill=hex_rgb("#c89e54") + (255,))),
        "icon_talisman": lambda d: (d.rectangle([7, 3, 16, 20], fill=hex_rgb("#e8d49c") + (255,)), d.rectangle([11, 6, 12, 17], fill=hex_rgb("#b83a30") + (255,)), d.rectangle([9, 9, 14, 10], fill=hex_rgb("#b83a30") + (255,))),
        "icon_boots": lambda d: (d.rectangle([6, 6, 11, 18], fill=hex_rgb("#4a423b") + (255,)), d.rectangle([6, 15, 17, 19], fill=hex_rgb("#36302b") + (255,)), d.rectangle([9, 9, 10, 12], fill=hex_rgb("#6ca393") + (255,))),
        "icon_pill": lambda d: (d.rectangle([7, 7, 16, 18], fill=hex_rgb("#a87b4f") + (255,)), d.rectangle([9, 4, 14, 6], fill=hex_rgb("#c89e54") + (255,)), d.rectangle([10, 10, 13, 14], fill=hex_rgb("#7ce0a8") + (255,))),
        "icon_heart": lambda d: (d.rectangle([5, 6, 10, 12], fill=hex_rgb("#bd4a3e") + (255,)), d.rectangle([13, 6, 18, 12], fill=hex_rgb("#bd4a3e") + (255,)), d.rectangle([6, 9, 17, 15], fill=hex_rgb("#bd4a3e") + (255,)), d.rectangle([9, 15, 14, 18], fill=hex_rgb("#bd4a3e") + (255,)))
    }
    for name, fn in specs.items():
        img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        fn(d)
        add_outline(img).save(os.path.join(OUT_DIR, name + ".png"))


def make_ui_skins_only():
    # 松烟青墨底 (#172026 -> #11181d) + 鎏金细框 (#c89e54) + 四角青玉回纹 (#6ca393)
    make_ui_panel("ui_panel_ink.png", "#1b252c", "#12191e", "#0d1216", "#c89e54", "#6ca393")
    make_ui_panel("ui_panel_paper.png", "#efe6d5", "#ded0b7", "#2c3438", "#7d6b52", "#4f7d70")
    make_ui_button("ui_btn_normal.png", "#27333b", "#1b242a", "#5c5344", "#9e8869")
    make_ui_button("ui_btn_hover.png", "#34444f", "#243038", "#c89e54", "#f0d79c")
    make_ui_button("ui_btn_gold.png", "#7a5e35", "#543f20", "#e0bc75", "#f0d79c")
    make_ui_button("ui_btn_jade.png", "#3d6b5f", "#2b4d44", "#76ad9d", "#e0bc75")
    make_ui_button("ui_btn_cinnabar.png", "#a33930", "#73241d", "#db7a6e", "#f0d79c")
    make_ui_button("ui_btn_paper.png", "#efe6d5", "#d8cab0", "#4f595e", "#4f7d70", is_paper=True)
    make_seal_red()
    print("BUILD_UI_SKINS_DONE")


def main():
    make_ui_skins_only()
    make_world_map_scroll()
    make_battle_arena_ink()

    draw_cultivator_sprite("unit_inner_tank.png", "#544b42", "#c89e54", weapon="shield")
    draw_cultivator_sprite("unit_inner_talisman.png", "#8c4438", "#e0b25c", weapon="staff")
    draw_cultivator_sprite("unit_outer_elder.png", "#3b5952", "#c89e54", weapon="sword", crown=True)
    draw_cultivator_sprite("unit_inner_elder.png", "#324c5c", "#e3bf74", weapon="staff", crown=True)
    draw_cultivator_sprite("unit_guardian.png", "#563a5c", "#e6be6c", weapon="both", crown=True)
    draw_cultivator_sprite("unit_ancestor.png", "#e8e4da", "#c89e54", hair="#e8e4da", weapon="sword", crown=True, beard=True)
    draw_cultivator_sprite("unit_demon.png", "#4d2226", "#b83935", hair="#1c171a", weapon="sword")
    draw_cultivator_sprite("unit_enemy_sect.png", "#594333", "#c47f45", weapon="sword")
    make_beasts()
    make_icons()
    print("BUILD_INK_VISUALS_DONE")


if __name__ == "__main__":
    main()
