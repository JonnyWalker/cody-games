# input: a bitmap file, only using "cody compatible colors" (see below) and only 4 colors per tile
# output: 65c02 assembly compatible pixel and color bytes
import sys
import os
from pathlib import Path


if len(sys.argv) > 1:
    FILE = sys.argv[1]
else:
    FILE = "tiles/Foods/Apple.bmp"

# define cody compatible colors
BLACK       = (0x00, 0x00, 0x00)
WHITE       = (0xff, 0xff, 0xff)
RED         = (0xcc, 0x00, 0x00)
GREEN       = (0x33, 0xff, 0x66)
BLUE        = (0x0d, 0x00, 0x66)
YELLOW      = (0xff, 0xe6, 0x99)
PURPLE      = (0xcc, 0x00, 0x99)
CYAN        = (0x99, 0xff, 0xd9)
ORANGE      = (0xff, 0xbf, 0x99)
BROWN       = (0xcc, 0x4d, 0x00)
GRAY        = (0x99, 0x99, 0x99)
LIGHT_GRAY  = (0xcc, 0xcc, 0xcc)
DARK_GRAY   = (0x66, 0x66, 0x66)
LIGHT_RED   = (0xff, 0x99, 0x99)
LIGHT_GREEN = (0x99, 0xff, 0xb3)
LIGHT_BLUE  = (0xa6, 0x99, 0xff)

COMPATIBLE_COLORS = [BLACK, WHITE, RED, CYAN,
                     PURPLE, GREEN, BLUE, YELLOW,
                     ORANGE, BROWN, LIGHT_RED, DARK_GRAY,
                     GRAY, LIGHT_GREEN, LIGHT_BLUE, LIGHT_GRAY]
COLOR_MAP = {x:i for i, x in enumerate(COMPATIBLE_COLORS)}
tile_counter = 0
debug_label = Path(FILE).stem

# edit those line
SHARED_COLOR11 = BLACK
SHARED_COLOR10 = WHITE
GROUP_BINARY = False
PREFER_PYGAME = False

# init
try:
    if PREFER_PYGAME:
        raise ImportError
    from PIL import Image

    image = Image.open(FILE)
    size = image.size
    # image.show()

    def get_color_at(x, y):
        return tuple(image.getpixel((x, y)))[:3]
except ImportError:
    import pygame

    os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = "hide"
    pygame.init()
    surface = pygame.image.load(FILE)
    size = surface.get_size()

    def get_color_at(x, y):
        return tuple(surface.get_at((x, y)))[:3]

# check size
width, height = size
if width < 4 or width % 4 != 0 or height<8 or height % 8 != 0 :
    print("Error. Picture width must be multiple of 4")
    print("Your resolution:", size)
    exit(0)
if height < 8 or height % 8 != 0 :
    print("Error. Picture height must be multiple of 8")
    print("Your resolution:", size)
    exit(0)

# check colors
for y in range(height):
    for x in range(width):
        color = get_color_at(x, y)
        illegal_color = True
        for c in COMPATIBLE_COLORS:
            if c == color:
                illegal_color = False
        if illegal_color:
            print("Error. Illegal color ",color, " at ", (x,y))
            exit(0)

# [x1,x2[ and [y1,y2[
def compute_pixels_and_color(x1,x2,y1,y2):
    # analyize colors of 4x8 pixel tile
    # and compute color mapping of pixels
    assert (x2-x1) == 4
    assert (y2-y1) == 8
    global tile_counter
    used_colors = set()
    for y in range(y1, y2):
        for x in range(x1, x2):
            color = get_color_at(x, y)
            used_colors.add(color)

    used_colors_without_shared = set(used_colors)
    if SHARED_COLOR11 in used_colors_without_shared:
        used_colors_without_shared.remove(SHARED_COLOR11)
    if SHARED_COLOR10 in used_colors_without_shared:
        used_colors_without_shared.remove(SHARED_COLOR10)
    other_colors = list(used_colors_without_shared)
    if len(other_colors) > 2:
        print("Warning: More than two (non shared) colors used")
        print("in tile (",x1,",",y1,")-(",x2,",",y2,")")
        print("Colors:", other_colors)
    color_mapping = {SHARED_COLOR11:"11", SHARED_COLOR10:"10"}
    if len(other_colors)==2:
        color_mapping.update({other_colors[0]:"00"})
        color_mapping.update({other_colors[1]:"01"})
    elif len(other_colors)==1:
        color_mapping.update({other_colors[0]:"00"})

    # now compute pixel data
    if tile_counter % 32 == 0:
        print(f"\nCHARDATA{tile_counter//32}")
    # assembly comment to find tiles
    pixel_data = "; "+debug_label+" "+str(tile_counter%16)+"\n"
    tile_counter+=1
    for y in range(y1, y2):
        pixel_data += ".BYTE %"
        for x in range(x1, x2):
            if GROUP_BINARY and x != x1:
                pixel_data += "_"
            color = get_color_at(x, y)
            pixel_data += color_mapping[color]
        pixel_data += "\n"

    # now compute color data
    # e.g looks like '$2E'
    color_data = "$"
    if len(other_colors) == 2:
        value0 = format(COLOR_MAP[other_colors[0]], '1x')
        value1 = format(COLOR_MAP[other_colors[1]], '1x')

    elif len(other_colors) == 1:
        value0 = format(COLOR_MAP[other_colors[0]], '1x')
        value1 = format(COLOR_MAP[SHARED_COLOR11], '1x')  # default
        color_data += value0
    else:
        assert len(other_colors)==0
        value0 = format(COLOR_MAP[SHARED_COLOR10], '1x')  # default
        value1 = format(COLOR_MAP[SHARED_COLOR11], '1x')  # default
    color_data = "$"+value1+value0

    return pixel_data, color_data

color_list = []
for j in range(height//8):
    color_row = []
    for i in range(width//4):
        pixel_data, color_data = compute_pixels_and_color(i*4,i*4+4,j*8,j*8+8)
        color_row.append(color_data)
        print(pixel_data)
    color_list.append(color_row)

# print color data
print("; "+debug_label + " color")
for index, color_row in enumerate(color_list):
    color_data = ".BYTE "
    for cd in color_row[:-1]:
        color_data += cd+","
    color_data+= color_row[-1]
    print(color_data)
