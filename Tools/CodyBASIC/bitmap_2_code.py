# python bitmap_2_code.py
#
# input: a 4 color bmp file
# only use the colors white, blue, red and black
import sys
import os

if len(sys.argv) > 1:
    FILE = sys.argv[1]
else:
    FILE = "sprites/cursor.bmp"

LINE_NUMBER = 100
TRANSPARENT = (0xFF, 0xFF, 0xFF)  # White
COLOR01 = (0x00, 0x00, 0xFF)      # Blue
COLOR02 = (0xFF, 0x00, 0x00)      # Red
SHARED_COLOR = (0x00, 0x00, 0x00) # Black
SPRITE_W = 12
SPRITE_H = 21
EXTEND_TO_64 = True
GROUP_BINARY = True
PREFER_PYGAME = False

try:
    if PREFER_PYGAME:
        raise ImportError
    from PIL import Image

    image = Image.open(FILE)
    # image.show()

    def get_color_at(x, y):
        return tuple(image.getpixel((x, y)))[:3]
except ImportError:
    import pygame

    os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = "hide"
    pygame.init()
    surface = pygame.image.load(FILE)
    # CODY_SCREEN_W = 12
    # CODY_SCREEN_H = 21
    # SX = 10 # scale x
    # SY = 10 # scale y
    # screen = pygame.display.set_mode((CODY_SCREEN_W*SX, CODY_SCREEN_H*SY))
    # pygame.display.set_caption("Cody Bitmap Viewer")

    def get_color_at(x, y):
        return tuple(surface.get_at((x, y)))[:3]


# returns byte of four pixels
def get_sprite_data_4_pixel(x, y):
    value = 0
    for i in range(4):
        color = get_color_at(x + i, y)
        if color == TRANSPARENT:
            bits = 0b00
        elif color == COLOR01:
            bits = 0b01
        elif color == COLOR02:
            bits = 0b10
        elif color == SHARED_COLOR:
            bits = 0b11
        else:
            raise ValueError(str(color))
        value |= bits << (6 - (i * 2))
    return value


# get all 63 bytes of sprite graphic
data = []
for y in range(SPRITE_H):
    for x in range(SPRITE_W // 4):
        data.append(get_sprite_data_4_pixel(0 + x * 4, y))
if EXTEND_TO_64:
    data.append(0)  # force len 64

import itertools

# generate basic code
code = ""
for index, line in enumerate(itertools.batched(data, n=8)):
    code += f"{LINE_NUMBER + (index + 1) * 10} DATA "
    code += ",".join(map(str, line))
    code += "\n"
print(code)

# generate Assembly code


def value_to_bin_str(value):
    value_str = f"{value:08b}"
    if GROUP_BINARY:
        value_str = "_".join(
            "".join(chars) for chars in itertools.batched(value_str, n=2)
        )
    return f"%{value_str}"


code = "; assembly code:\n"
code += ".ALIGN 64\n"  # only required if using this as sprite source directly without copying
for line in itertools.batched(data, n=3):
    code += ".BYTE "
    code += ", ".join(map(value_to_bin_str, line))
    code += "\n"
print(code)
