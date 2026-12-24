from PIL import Image, ImageDraw, ImageFont
import os
os.makedirs('/tmp/photos', exist_ok=True)
for n, t, c in (('com.instagram.android', '인', '#c65b7c'), ('com.google.android.youtube', '유', '#a8455f'), ('com.nhn.android.webtoon', '네', '#6f8f72')):
    i = Image.new('RGBA', (288, 288)); d = ImageDraw.Draw(i); d.rounded_rectangle((0, 0, 287, 287), 72, fill=c)
    d.text((144, 140), t, font=ImageFont.truetype('/tmp/fonts/NotoSansKR-Bold.ttf', 150), fill='#fff', anchor='mm'); i.save(f'/tmp/photos/{n}.png')
