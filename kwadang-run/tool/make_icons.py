"""꽈당런 아이콘·로고 그림을 만든다. 게임 속 주인공(world_painter.dart _player)과 같은 모양."""
import math, sys
from PIL import Image, ImageDraw

OUT = sys.argv[1]
SS = 4  # 슈퍼샘플링 배율

INK = (0x24, 0x14, 0x2B, 255)
ORANGE = (0xFF, 0x8A, 0x2A, 255)
HIGHLIGHT = (0xFF, 0xB0, 0x66, 255)
RED = (0xE2, 0x45, 0x3C, 255)
FOOT = (0xC9, 0x5F, 0x16, 255)
WHITE = (255, 255, 255, 255)
YELLOW = (0xFF, 0xD2, 0x3F, 255)
SKY_TOP = (0x2F, 0xB4, 0xC4)
SKY_BOTTOM = (0xC6, 0xF3, 0xE6)
HILL = (0x55, 0xB9, 0xA6, 255)
GRASS = (0x6C, 0xC2, 0x4A, 255)
DIRT = (0x8A, 0x5A, 0x3B, 255)


def hexrgb(c):
    return '#%02x%02x%02x' % c[:3]


class Pen:
    """게임 좌표(몸 반지름 18)를 그림 좌표로 바꿔 그린다."""

    def __init__(self, d, cx, cy, scale, deg):
        self.d, self.cx, self.cy, self.s = d, cx, cy, scale
        self.a = math.radians(deg)

    def pt(self, x, y):
        ca, sa = math.cos(self.a), math.sin(self.a)
        return (self.cx + (x * ca - y * sa) * self.s, self.cy + (x * sa + y * ca) * self.s)

    def circle(self, x, y, r, fill, outline=None, width=0):
        px, py = self.pt(x, y)
        rr = r * self.s
        self.d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=fill, outline=outline,
                       width=int(width * self.s) if outline else 0)

    def poly(self, pts, fill, outline=None, width=0):
        p = [self.pt(x, y) for x, y in pts]
        self.d.polygon(p, fill=fill)
        if outline:
            self.d.line(p + [p[0]], fill=outline, width=int(width * self.s), joint='curve')


def character(d, cx, cy, scale, deg):
    p = Pen(d, cx, cy, scale, deg)
    o = 2.2  # 테두리 두께(게임 단위)
    # 발
    for fx, fy in ((-10, 17), (10, 16)):
        p.circle(fx, fy, 5 + o, INK)
        p.circle(fx, fy, 5, FOOT)
    # 머리띠 꼬리(뒤)
    tail = [(-16, -10), (-31, -16), (-29, -5)]
    p.poly(tail, RED, INK, o)
    # 몸
    p.circle(0, 0, 18 + o, INK)
    p.circle(0, 0, 18, ORANGE)
    p.circle(-6, -7, 6, HIGHLIGHT)
    # 머리띠(몸 안쪽만)
    def chord(y):
        return math.sqrt(max(0.0, 18 * 18 - y * y))
    y0, y1 = -11, -5
    band = [(-chord(y0), y0), (chord(y0), y0), (chord(y1), y1), (-chord(y1), y1)]
    p.poly(band, RED)
    # 눈
    p.circle(3, 1, 5, WHITE)
    p.circle(12, 1, 4.5, WHITE)
    p.circle(5, 2, 2.4, INK)
    p.circle(13.5, 2, 2.2, INK)


def star(d, cx, cy, r, deg=0, fill=YELLOW, outline=INK, width=0):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.45
        a = math.radians(deg - 90 + i * 36)
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d.polygon(pts, fill=fill)
    if width:
        d.line(pts + [pts[0]], fill=outline, width=width, joint='curve')


def sky(img):
    w, h = img.size
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / (h - 1)
        c = tuple(int(SKY_TOP[i] + (SKY_BOTTOM[i] - SKY_TOP[i]) * t) for i in range(3)) + (255,)
        d.line((0, y, w, y), fill=c)


def ground(img, top):
    w, h = img.size
    d = ImageDraw.Draw(img)
    d.ellipse((-0.2 * w, top - 0.16 * h, 0.75 * w, top + 0.3 * h), fill=HILL)
    d.ellipse((0.45 * w, top - 0.1 * h, 1.35 * w, top + 0.3 * h), fill=HILL)
    d.rectangle((0, top, w, h), fill=DIRT)
    d.rectangle((0, top, w, top + 0.05 * h), fill=GRASS)
    for i in range(7):
        x = (i + 0.5) * w / 7
        d.ellipse((x - 0.012 * w, top + 0.11 * h, x + 0.012 * w, top + 0.135 * h), fill=(0x7A, 0x4D, 0x31, 255))


def sparkles(d, cx, cy, s):
    """넘어지는 순간의 별 세 개."""
    star(d, cx - 30 * s, cy - 26 * s, 7 * s, 10, width=int(1.6 * s))
    star(d, cx + 27 * s, cy - 30 * s, 5.5 * s, -15, width=int(1.4 * s))
    star(d, cx + 33 * s, cy - 8 * s, 4 * s, 20, width=int(1.2 * s))


def make(size, draw, bg=None):
    big = size * SS
    img = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    if bg:
        bg(img)
    if draw:
        draw(ImageDraw.Draw(img), big)
    return img.resize((size, size), Image.LANCZOS)


def full_bg(img):
    sky(img)
    ground(img, img.size[1] * 0.74)


def char_on(scale_frac, cy_frac=0.5, with_stars=True, deg=-22):
    def f(d, big):
        s = big * scale_frac / 36  # 몸 지름 36 → scale_frac 비율
        cx, cy = big * 0.5, big * cy_frac
        if with_stars:
            sparkles(d, cx, cy, s)
        character(d, cx + 1 * s, cy + 3 * s, s, deg)
    return f


# 앱 아이콘(옛 방식): 하늘·땅 위에 넘어지는 주인공
make(1024, char_on(0.40, 0.5), full_bg).save(f'{OUT}/icon.png')
# 적응형 아이콘: 배경과 앞그림(안전 영역 66% 안)
make(1024, None, full_bg).save(f'{OUT}/icon-background.png')
make(1024, char_on(0.36, 0.52)).save(f'{OUT}/icon-foreground.png')
# 인트로·스플래시 로고(투명 배경)
make(512, char_on(0.56, 0.54)).save(f'{OUT}/logo.png')
# 안드로이드 12+ 스플래시: 1152 그림의 가운데 768 원 안에
make(1152, char_on(0.26, 0.52)).save(f'{OUT}/splash-android12.png')
print('ok')
