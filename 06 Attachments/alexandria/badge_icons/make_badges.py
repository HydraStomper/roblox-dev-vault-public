# Badge icons (Alexandria): the store icons' look (navy disc, taxi-check ring) with a coloured centre, a big
# symbol and one short word, so a kid can read it at a glance. Run: python3 make_badges.py <out dir>
import sys, math
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]
S = 512
YEL, BLK, WHITE = (255,205,40), (20,20,24), (255,255,255)
F = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
def font(n): return ImageFont.truetype(F, n)
def badge(name, centre, big, word, big_size=200):
    im = Image.new("RGBA", (S,S), (0,0,0,0)); d = ImageDraw.Draw(im)
    d.ellipse((8,8,S-8,S-8), fill=BLK)
    for i in range(28):
        d.pieslice((8,8,S-8,S-8), 360*i/28, 360*(i+1)/28, fill=YEL if i%2==0 else BLK)
    d.ellipse((44,44,S-44,S-44), fill=centre)
    if big == "STAR":  # the font has no star or heart glyph: draw them
        pts = [(256 + (130 if i % 2 == 0 else 55) * math.cos(math.radians(-90 + 36 * i)),
                200 + (130 if i % 2 == 0 else 55) * math.sin(math.radians(-90 + 36 * i))) for i in range(10)]
        d.polygon(pts, fill=YEL, outline=BLK, width=10)
    elif big == "HEART":
        d.ellipse((136, 90, 266, 220), fill=YEL); d.ellipse((246, 90, 376, 220), fill=YEL)
        d.polygon([(142, 180), (370, 180), (256, 320)], fill=YEL)
    texts = ((word, 350, 70, WHITE),) if big in ("STAR", "HEART") else ((big, 95 if big_size >= 180 else 130, big_size, YEL), (word, 350, 70, WHITE))
    for text, y, size, fill in texts:
        f = font(size); w = d.textlength(text, font=f)
        d.text(((S-w)/2, y), text, font=f, fill=fill, stroke_width=10, stroke_fill=BLK)
    im.save(f"{OUT}/{name}.png")
NAVY, GREEN, TEAL, PINK, ORANGE, PURPLE, RED = (16,24,56), (40,140,70), (0,140,150), (210,60,110), (220,110,20), (110,60,170), (190,45,40)
badge("FirstFare", NAVY, "1", "FIRST FARE")
badge("Fares100", GREEN, "100", "TAXI PRO", 170)
badge("NewCar", TEAL, "NEW", "WHEELS", 150)
badge("AllCars", PURPLE, "ALL", "GARAGE", 170)
badge("BikeRun", TEAL, "1000", "SEA ROAD", 130)
badge("RaceWin", ORANGE, "1st", "WINNER!", 190)
badge("TopRank", NAVY, "STAR", "TOP COP")
badge("Friend", PINK, "HEART", "FRIENDS")
badge("Streak7", GREEN, "7", "DAYS", 220)
badge("Special", BLK, "VIP", "DRIVER", 170)
