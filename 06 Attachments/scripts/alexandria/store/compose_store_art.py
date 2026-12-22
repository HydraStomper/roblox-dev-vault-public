from PIL import Image, ImageDraw, ImageFont, ImageFilter
import sys,os
D=os.path.dirname(os.path.abspath(__file__))  # put the four s_*.jpg Studio captures next to this script
OUT="<vault>/06 Attachments/alexandria/store"
os.makedirs(OUT,exist_ok=True)
NAVY=(16,28,56); YEL=(255,204,0); WHITE=(255,255,255)
F="/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
if not os.path.exists(F): F="/System/Library/Fonts/Supplemental/Impact.ttf"
def font(s): return ImageFont.truetype(F,s)
def check(d,x,y,w,h,s):
    for i in range(0,w,s):
        for j in range(0,h,s):
            d.rectangle([x+i,y+j,x+i+s-1,y+j+s-1],fill=YEL if ((i//s+j//s)%2==0) else NAVY)
def outlined(d,xy,t,f,fill,out=NAVY,sw=8):
    d.text(xy,t,font=f,fill=fill,stroke_width=sw,stroke_fill=out)
def thumb(src,mode,name,dst):
    im=Image.open(f"{D}/{src}").convert("RGB")
    w,h=im.size; ch=int(w*9/16); im=im.crop((0,(h-ch)//2,w,(h-ch)//2+ch)).resize((1920,1080),Image.LANCZOS)
    d=ImageDraw.Draw(im)
    # top-left banner
    check(d,0,0,1920,24,24)
    f=font(150); outlined(d,(60,50),name,f,YEL,sw=10)
    f2=font(90); tw=d.textlength(mode,font=f2)
    d.rounded_rectangle([60,230,60+tw+80,350],radius=30,fill=NAVY,outline=YEL,width=8)
    d.text((100,242),mode,font=f2,fill=WHITE)
    check(d,0,1080-24,1920,24,24)
    im.save(f"{OUT}/{dst}",quality=82,optimize=True)
NAME="SEA ROAD RUSH"
thumb("s_taxi.jpg","FREE ROAM TAXI",NAME,"thumb_1_free_roam.jpg")
thumb("s_bike.jpg","BIKE DASH",NAME,"thumb_2_bike_dash.jpg")
thumb("s_check.jpg","CHECKPOINT",NAME,"thumb_3_checkpoint.jpg")
thumb("s_race.jpg","RACING",NAME,"thumb_4_racing.jpg")
# icon
im=Image.open(f"{D}/s_taxi.jpg").convert("RGB")
im=im.crop((215,110,715,610-9)) if False else im.crop((230,120,680,570)).resize((512,512),Image.LANCZOS)
d=ImageDraw.Draw(im)
check(d,0,512-40,512,40,20)
check(d,0,0,512,20,20)
im.save(f"{OUT}/icon_512.jpg",quality=88,optimize=True)
