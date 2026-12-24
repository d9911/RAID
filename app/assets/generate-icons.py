"""Regenerate original RAID icon; requires Python 3 and Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
root = Path(__file__).resolve().parent
im = Image.new('RGBA', (1024,1024), (0,0,0,0))
d = ImageDraw.Draw(im)
d.rounded_rectangle((0,0,1023,1023), radius=220, fill='#131821')
d.rounded_rectangle((165,135,859,889), radius=85, fill='#263747')
for y in (195,405,615):
    d.rounded_rectangle((225,y,799,y+155), radius=34, fill='#70d7c2')
    d.rounded_rectangle((275,y+55,570,y+98), radius=18, fill='#173f46')
    d.ellipse((680,y+52,733,y+105), fill='#173f46')
d.line((350,840,674,840), fill='#70d7c2', width=18)
im.save(root/'app.ico',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
im.resize((512,512),Image.Resampling.LANCZOS).save(root/'app.png')
