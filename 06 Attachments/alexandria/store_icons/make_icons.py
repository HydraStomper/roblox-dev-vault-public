# Store icons: navy disc, yellow ring with taxi checks, a simple symbol and a big word.
import sys, math
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]
S = 512
YEL, BLK, NAVY, WHITE = (255,205,40), (20,20,24), (16,24,56), (255,255,255)
F = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
def font(n): return ImageFont.truetype(F, n)
def base():
    im = Image.new("RGBA", (S,S), (0,0,0,0)); d = ImageDraw.Draw(im)
    d.ellipse((8,8,S-8,S-8), fill=BLK)
    n = 28  # taxi check ring
    for i in range(n):
        a0, a1 = 360*i/n, 360*(i+1)/n
        d.pieslice((8,8,S-8,S-8), a0, a1, fill=YEL if i%2==0 else BLK)
    d.ellipse((44,44,S-44,S-44), fill=NAVY)
    return im, d
def word(d, text, y, size, fill=WHITE):
    f = font(size); w = d.textlength(text, font=f)
    d.text(((S-w)/2, y), text, font=f, fill=fill, stroke_width=8, stroke_fill=BLK)
def coin(d, cx, cy, r):
    d.ellipse((cx-r,cy-r,cx+r,cy+r), fill=YEL, outline=BLK, width=8)
    d.ellipse((cx-r*0.62,cy-r*0.62,cx+r*0.62,cy+r*0.62), outline=(200,140,0), width=7)
def car(d, cx, cy, body, roof_sign=False):
    d.rounded_rectangle((cx-150,cy-30,cx+150,cy+50), 30, fill=body, outline=BLK, width=8)
    d.polygon([(cx-90,cy-30),(cx-55,cy-95),(cx+60,cy-95),(cx+100,cy-30)], fill=body, outline=BLK)
    d.line([(cx-90,cy-30),(cx-55,cy-95),(cx+60,cy-95),(cx+100,cy-30)], fill=BLK, width=8)
    d.polygon([(cx-70,cy-35),(cx-45,cy-82),(cx,cy-82),(cx,cy-35)], fill=(150,210,255))
    d.polygon([(cx+12,cy-35),(cx+12,cy-82),(cx+52,cy-82),(cx+80,cy-35)], fill=(150,210,255))
    for wx in (cx-90, cx+90):
        d.ellipse((wx-38,cy+12,wx+38,cy+88), fill=BLK); d.ellipse((wx-16,cy+34,wx+16,cy+66), fill=(170,170,180))
    if roof_sign:
        d.rounded_rectangle((cx-45,cy-135,cx+45,cy-95), 10, fill=BLK, outline=YEL, width=5)
        f = font(30); w = d.textlength("VIP", font=f); d.text((cx-w/2, cy-133), "VIP", font=f, fill=YEL)
def save(im, name): im.save(f"{OUT}/{name}.png")

im,d = base(); coin(d, 256, 200, 105); word(d, "2x", 290, 170, YEL); save(im, "Coins2x")
im,d = base(); car(d, 256, 250, (230,180,30), True); word(d, "GOLD", 340, 90, YEL); save(im, "GoldTaxi")
im,d = base()
for i,c in enumerate([(230,60,50),(70,190,90),(0,190,200),(255,80,120),(255,205,40)]):
    a = math.radians(-90 + i*72); x, y = 256+105*math.cos(a), 220+105*math.sin(a)
    d.ellipse((x-52,y-52,x+52,y+52), fill=c, outline=BLK, width=7)
word(d, "PAINT", 345, 80); save(im, "PaintStudio")
im,d = base()
def flame(cx, cy, s, c):
    pts = [(cx, cy-1.0*s), (cx+0.45*s, cy-0.2*s), (cx+0.55*s, cy+0.35*s), (cx, cy+0.75*s), (cx-0.55*s, cy+0.35*s), (cx-0.45*s, cy-0.2*s), (cx-0.15*s, cy-0.45*s)]
    d.polygon(pts, fill=c, outline=BLK); d.line(pts+[pts[0]], fill=BLK, width=7)
flame(256, 215, 150, (90,120,255)); flame(256, 250, 90, (180,90,255)); flame(256, 275, 45, (120,255,160))
word(d, "FLAMES", 355, 70); save(im, "TurboFlames")
im,d = base()
d.rounded_rectangle((170,110,330,320), 24, fill=(230,60,50), outline=BLK, width=9)
d.rectangle((300,120,360,150), fill=BLK); d.rounded_rectangle((200,150,300,230), 12, fill=WHITE, outline=BLK, width=6)
f = font(64); d.text((214,154), "x2", font=f, fill=BLK)
word(d, "BIG TANK", 345, 66); save(im, "BigTank")
for name, n, label in (("CoinsSmall",1,"SMALL"),("CoinsMedium",3,"BAG"),("CoinsLarge",6,"CHEST")):
    im,d = base()
    pos = {1:[(256,215)],3:[(196,240),(316,240),(256,175)],6:[(166,260),(256,260),(346,260),(211,190),(301,190),(256,125)]}[n]
    r = {1:105,3:72,6:58}[n]
    for x,y in pos: coin(d, x, y, r)
    word(d, label, 345, 80, YEL); save(im, name)

# round 2: Starter Pack, Rush Boost, Fleet Manager
im,d = base()
d.rounded_rectangle((150,120,362,300), 18, fill=(70,190,90), outline=BLK, width=9)  # gift box
d.rectangle((240,120,272,300), fill=YEL); d.rectangle((150,195,362,225), fill=YEL)
d.rounded_rectangle((150,120,362,300), 18, outline=BLK, width=9)
d.ellipse((200,80,256,130), outline=YEL, width=14); d.ellipse((256,80,312,130), outline=YEL, width=14)
word(d, "STARTER", 335, 72, YEL); save(im, "StarterPack")
im,d = base()
d.ellipse((150,100,362,312), fill=WHITE, outline=BLK, width=9)  # stopwatch
d.rectangle((236,72,276,104), fill=BLK)
d.pieslice((168,118,344,294), -90, 0, fill=YEL)
d.line([(256,206),(256,130)], fill=BLK, width=10); d.line([(256,206),(318,206)], fill=BLK, width=10)
word(d, "RUSH x2", 330, 76, YEL); save(im, "RushBoost")
im,d = base()
for cx, cy in ((180,170),(332,170),(256,250)): d.rounded_rectangle((cx-62,cy-28,cx+62,cy+28), 14, fill=YEL, outline=BLK, width=7)
coin(d, 256, 150, 40)
word(d, "24H", 300, 90, YEL); word(d, "FLEET", 395, 56); save(im, "FleetManager")
