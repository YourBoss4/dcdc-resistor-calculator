#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
零依赖生成微信小程序 tabBar 图标 (81x81 PNG)
用法: python3 gen_icons.py
输出: ../images/tab_*.png
"""
import os
import math
import struct
import zlib

SIZE = 81          # 输出尺寸
SS = 3             # 超采样倍数
W = SIZE * SS      # 画布尺寸
LW = 4.6           # 线宽(输出尺度)


# ---------- PNG 编码器 (零依赖) ----------
def write_png(path, pixels):
    """pixels: list of rows, each row is list of (r,g,b,a)"""
    raw = bytearray()
    for row in pixels:
        raw.append(0)  # filter type 0
        for (r, g, b, a) in row:
            raw += bytes((r, g, b, a))

    def chunk(tag, data):
        c = struct.pack('>I', len(data)) + tag + data
        c += struct.pack('>I', zlib.crc32(tag + data) & 0xFFFFFFFF)
        return c

    ihdr = struct.pack('>IIBBBBB', len(pixels[0]), len(pixels), 8, 6, 0, 0, 0)
    png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', ihdr)
    png += chunk(b'IDAT', zlib.compress(bytes(raw), 9))
    png += chunk(b'IEND', b'')
    with open(path, 'wb') as f:
        f.write(png)


# ---------- 绘图基元 (距离场) ----------
class Canvas:
    def __init__(self):
        self.w = W
        self.h = W
        # 累积每像素到最近图形的距离(取 min)，用于 union
        self.dist = [[1e9] * W for _ in range(W)]
        self.fill = [[0.0] * W for _ in range(W)]

    def _seg_dist(self, px, py, ax, ay, bx, by):
        dx, dy = bx - ax, by - ay
        if dx == 0 and dy == 0:
            return math.hypot(px - ax, py - ay)
        t = ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)
        t = max(0.0, min(1.0, t))
        return math.hypot(px - (ax + t * dx), py - (ay + t * dy))

    def stroke_line(self, a, b, closed=False):
        (ax, ay), (bx, by) = a, b
        for y in range(W):
            for x in range(W):
                d = self._seg_dist(x + 0.5, y + 0.5, ax, ay, bx, by)
                if d < self.dist[y][x]:
                    self.dist[y][x] = d

    def stroke_path(self, pts, closed=False):
        n = len(pts)
        rng = range(n) if closed else range(n - 1)
        for i in rng:
            self.stroke_line(pts[i], pts[(i + 1) % n])

    def stroke_circle(self, cx, cy, r):
        for y in range(W):
            for x in range(W):
                d = abs(math.hypot(x + 0.5 - cx, y + 0.5 - cy) - r)
                if d < self.dist[y][x]:
                    self.dist[y][x] = d

    def stroke_arc(self, cx, cy, r, a0, a1):
        """角度制, a0->a1 顺时针"""
        step = 0.4
        a = a0
        pts = []
        while (a1 > a0 and a <= a1) or (a1 < a0 and a >= a1):
            ra = math.radians(a)
            pts.append((cx + r * math.cos(ra), cy + r * math.sin(ra)))
            a += step if a1 > a0 else -step
        self.stroke_path(pts)

    def fill_poly(self, pts):
        """扫描线填充"""
        for y in range(W):
            py = y + 0.5
            xs = []
            n = len(pts)
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= py < y2) or (y2 <= py < y1):
                    xs.append(x1 + (py - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(xs[i]), int(xs[i + 1]) + 1):
                    if 0 <= x < W:
                        self.fill[y][x] = 1.0

    def fill_circle(self, cx, cy, r):
        for y in range(W):
            for x in range(W):
                if math.hypot(x + 0.5 - cx, y + 0.5 - cy) <= r:
                    self.fill[y][x] = 1.0

    def render(self, color, fill_color=None):
        """超采样降采样 -> 输出 SIZE x SIZE RGBA"""
        fr, fg, fb = color
        if fill_color is None:
            fill_color = color
        br, bg, bb = fill_color
        half = LW * SS / 2.0
        out = []
        for oy in range(SIZE):
            row = []
            for ox in range(SIZE):
                acc = 0.0
                facc = 0.0
                for sy in range(SS):
                    for sx in range(SS):
                        y = oy * SS + sy
                        x = ox * SS + sx
                        d = self.dist[y][x]
                        # 抗锯齿: 距离到线宽边缘的过渡
                        a = 1.0 - max(0.0, min(1.0, (d - half + 0.5 * SS) / (1.0 * SS)))
                        if a > acc:
                            acc = a
                        if self.fill[y][x] > 0:
                            facc += 1.0
                facc /= (SS * SS)
                if acc < 0.01 and facc < 0.01:
                    row.append((0, 0, 0, 0))
                    continue
                # 合成: 填充在下, 描边在上
                a = facc
                r, g, b = br, bg, bb
                if acc > a:
                    a = acc
                    r, g, b = fr, fg, fb
                a = max(0.0, min(1.0, a))
                row.append((int(r), int(g), int(b), int(round(a * 255))))
            out.append(row)
        return out


def S(v):
    """把 24x24 视口坐标映射到画布坐标"""
    pad = 3.0
    scale = W * (1 - 2 * pad / 24.0) / 24.0
    off = W * pad / 24.0
    return off + v * scale


def P(x, y):
    return (S(x), S(y))


# ---------- 图标定义 (基于 24x24 视口) ----------
def icon_bolt():
    c = Canvas()
    # 闪电 (填充)
    c.fill_poly([P(13, 2), P(4, 14), P(11, 14), P(10, 22), P(20, 9.5), P(13, 9.5)])
    return c


def icon_chip():
    c = Canvas()
    # 芯片主体
    c.stroke_path([P(7, 7), P(17, 7), P(17, 17), P(7, 17)], closed=True)
    # 内部小方块
    c.stroke_path([P(10.2, 10.2), P(13.8, 10.2), P(13.8, 13.8), P(10.2, 13.8)], closed=True)
    # 引脚
    for x in (10, 14):
        c.stroke_line(P(x, 1.5), P(x, 7))
        c.stroke_line(P(x, 17), P(x, 22.5))
    for y in (10, 14):
        c.stroke_line(P(1.5, y), P(7, y))
        c.stroke_line(P(17, y), P(22.5, y))
    return c


def icon_help():
    """问号圆圈: 外圆 + 问号钩 + 点"""
    c = Canvas()
    c.stroke_circle(S(12), S(12), S(12) - S(3))
    # 问号上部弧: 圆心偏上, 从左上绕到右下
    c.stroke_arc(S(12), S(8.9), S(12) - S(9.4), 175, -35)
    # 问号竖钩
    c.stroke_line(P(13.9, 11.4), P(12, 13.6))
    # 点
    c.fill_circle(S(12), S(16.6), S(12) - S(11.2))
    return c


ICONS = {
    'dcdc': icon_bolt,
    'dis': icon_chip,
    'help': icon_help,
}

NORMAL = (139, 144, 160)      # #8b90a0
ACTIVE = (99, 102, 241)       # #6366f1


def main():
    out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'images')
    out_dir = os.path.normpath(out_dir)
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in ICONS.items():
        c = fn()
        write_png(os.path.join(out_dir, 'tab_%s.png' % name), c.render(NORMAL))
        write_png(os.path.join(out_dir, 'tab_%s_on.png' % name), c.render(ACTIVE))
        print('generated tab_%s.png / tab_%s_on.png' % (name, name))
    print('output ->', out_dir)


if __name__ == '__main__':
    main()
