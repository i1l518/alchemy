"""Draw six workroom interiors on the shop's 320 x 180 grid."""
from PIL import Image, ImageDraw

if __package__:
    from .palette import ROOT, load_palette, validate_palette
    from .gen_drawer import closed_drawer
else:
    from palette import ROOT, load_palette, validate_palette
    from gen_drawer import closed_drawer


OUT = ROOT / "art/candidates/workroom_bg"
P = load_palette()
(BRICK, COPPER, CREAM, SUN, WOOD, EDGE, DARK, WINE, RED, ORANGE, GOLD,
 LEMON, LIME, LEAF, PINE, FIR, LAKE, SKY, AQUA, WHITE, MIST, STEEL,
 SLATE, IRON, NIGHT, INK, RUBY, PLUM, PINK, ROSE, WALL, OAK) = P
SIZE = 320, 180
NEAREST = Image.Resampling.NEAREST


def start(color):
    global im, pen
    im = Image.new("RGB", SIZE, color)
    pen = ImageDraw.Draw(im)
    return im


def box(x, y, u, v, c):
    pen.rectangle((x, y, u, v), c)


def line(c, *pts, w=1):
    pen.line(pts, c, width=w)


def h(x, u, y, c):
    line(c, (x, y), (u, y))


def v(x, y, b, c):
    line(c, (x, y), (x, b))


def poly(c, *pts):
    pen.polygon(pts, c)


def oval(x, y, a, b, c):
    pen.ellipse((x-a, y-b, x+a, y+b), c)


def bevel(x, y, u, b, r, c):
    poly(c, (x+r,y), (u-r,y), (u,y+r), (u,b-r), (u-r,b),
         (x+r,b), (x,b-r), (x,y+r))


def motif(x, y, rows, key):
    for j, row in enumerate(rows):
        for i, k in enumerate(row):
            if k != ".":
                pen.point((x+i, y+j), key[k])


def diamond(x, y, r, c):
    poly(c, (x,y-r), (x+r,y), (x,y+r), (x-r,y))


def beam(a, b, width=10):
    for n, c in [(width, EDGE), (width-3, WOOD)]:
        line(c, a, b, w=n)


def upright(x):
    box(x-6, 0, x+6, 120, EDGE)
    box(x-4, 0, x+4, 119, WOOD)
    v(x-4, 0, 119, OAK)
    for y in (9, 93):
        box(x-7,y,x+7,y+5,EDGE)
        box(x-6,y+1,x+6,y+3,WOOD)
        h(x-5,x-1,y+1,SUN)


def wall(base, posts, rays):
    start(WALL)
    for x, width in rays:
        poly(CREAM, (x,0), (x+width,0), (x+base+width,base), (x+base,base))
    box(0,base,319,120,EDGE)
    box(0,base+1,319,base+3,WOOD)
    h(0,319,base+1,OAK)
    for x in range(-6,320,13):
        box(x,base+6,x+11,119,WOOD)
        v(x,base+6,119,OAK)
    for x in posts:
        upright(x)


def cottage(x, y, r, roof):
    box(x-r, y, x+r, y+26, EDGE)
    box(x-r+1,y,x+r-1,y+25, WALL)
    box(x+r+1,y,x+2*r,y+25,OAK)
    box(x+r,y-r-1,x+r+3,y-2,WOOD)
    poly(BRICK, (x,y-r), (x+r,y-r), (x+2*r+2,y), (x+r,y))
    poly(roof, (x,y-r), (x+r,y-r), (x+2*r,y-2), (x+r,y-2))
    poly(EDGE,(x-r-2,y),(x,y-r-2),(x+r+2,y))
    poly(CREAM,(x-r+1,y-1),(x,y-r),(x+r-1,y-1))
    line(roof, (x-r-2,y-1),(x,y-r-3),(x+r,y-1),w=2)
    v(x,y-r+1,y,WOOD)
    h(x-r,x+r,y,WOOD)
    box(x-4,y+2,x+4,y+11,WOOD)
    box(x-3,y+3,x+3,y+9,SKY)
    v(x,y+3,y+10,WOOD)
    h(x-3,x+3,y+6,WOOD)


def crown(x, y, r):
    for dx, dy, size in [(0,0,r),(-3,2,r-2),(4,2,r-2)]:
        oval(x+dx,y+dy,size,size-1,LEAF)
    oval(x-2,y-3,r-2,r-3,LIME)
    oval(x-r+1,y-1,3,3,LIME)
    box(x+1,y-2,x+3,y,LIME)
    if r > 7:
        for dx,dy in [(-7,2),(-2,3),(4,-3),(5,3)]:
            oval(x+dx,y+dy,3,2,LEAF)
        for dx,dy in [(-8,5),(-4,3),(2,-1),(6,-4)]:
            h(x+dx,x+dx+1,y+dy,LIME)
        oval(x-2,y+r-2,4,2,PINE)
        h(x+4,x+5,y+r-4,PINE)


def tree(x, y, r):
    box(x-2,y,x+2,y+55,EDGE)
    v(x-2,y,y+55,WOOD)
    line(EDGE,(x,y+18),(x-r,y+6),w=3)
    line(EDGE,(x,y+13),(x+r,y+1),w=2)
    for dx,dy in [(r,1),(-r,5),(0,0),(-4,-r)]:
        crown(x+dx,y+dy,r)


def view(left, top, right, bottom, scene):
    """Landscape behind the joined panes, cropped by the casing."""
    mid = (left+right)//2
    horizon = bottom-16
    for x,y in [(left+5,top+15),(mid+6,top+9),(right-28,top+27)]:
        h(x-5,x+20,y,WHITE)
        box(x,y-2,x+15,y,WHITE)
        box(x+4,y-4,x+10,y,WHITE)
    for x in range(left-20,right+35,26):
        t = horizon-9-(x%11)
        poly(STEEL, (x-32,horizon),(x,t),(x+32,horizon))
        poly(MIST,(x-11,t+7),(x,t),(x+5,t+4),(x,t+3))
    box(left,horizon,right,bottom,LIME)
    for x in range(left,right+8,7):
        oval(x,horizon,6,4+x%4,LEAF)
    if scene in (1,2,4,6):
        x = {1:mid-11, 2:left+22, 4:left+15, 6:left+11}[scene]
        cottage(x,horizon+1,13,RED)
        if scene == 2:
            cottage(mid+15,horizon+4,16,COPPER)
        if scene == 6:
            x = mid+1
            box(x-7,horizon-23,x+7,horizon+9,OAK)
            box(x-7,horizon-23,x+2,horizon+9,CREAM)
            box(x-3,horizon-17,x,horizon-10,SLATE)
            poly(WINE,(x-10,horizon-22),(x,horizon-44),(x+10,horizon-22))
            poly(RED,(x-9,horizon-23),(x,horizon-44),(x+2,horizon-23))
            v(x,horizon-49,horizon-43,EDGE)
            h(x,x+7,horizon-49,GOLD)
            h(x,x+4,horizon-48,GOLD)
    if scene in (3,5):
        box(left,horizon,right,bottom,AQUA)
        for x in range(left,right,21):
            h(x,x+8,horizon+4+x%6,WHITE)
        tree(left+9,top+18,13)
    if scene == 4:
        tree(right+5,top+16,9)
    elif scene != 6:
        tree(right-8,top+13,12 if scene != 5 else 16)
    for x in range(left-4,right+8,11):
        crown(x,bottom+2-(x%5),6)
    for x in range(left+4,right,13):
        box(x,bottom-4-x%3,x+1,bottom-3-x%3,LEMON)
        h(x+4,x+5,bottom-4,ROSE)


def window(x, t, a, b, arch, panes, scene, cross=None):
    """arch is the rise of the top curve. Use -1 for an oculus."""
    global im, pen
    room = im
    landscape = start(SKY)
    view(x-a,t,x+a,b,scene)
    for i in range(1,panes):
        u = x-a+2*a*i//panes
        box(u-2,t,u+1,b,EDGE)
        box(u-1,t,u,b,WOOD)
    if cross:
        box(x-a,cross-1,x+a,cross+2,EDGE)
        box(x-a,cross,x+a,cross+1,WOOD)
        h(x-a,x+a,cross,OAK)
    im, pen = room, ImageDraw.Draw(room)
    mask = Image.new("1", SIZE)
    m = ImageDraw.Draw(mask)
    for n,c in [(7,EDGE),(5,WOOD),(2,OAK),(1,EDGE),(0,None)]:
        draw = pen if c else m
        color = c or 1
        if arch == -1:
            draw.ellipse((x-a-n,t-n,x+a+n,b+n),color)
        else:
            if arch:
                draw.ellipse((x-a-n,t-n,x+a+n,t+2*arch+n),color)
            draw.rectangle((x-a-n,t+arch if arch else t-n,x+a+n,b+n),color)
    room.paste(landscape,mask=mask)
    if arch != -1:
        plank(x-a-10,b+2,x+a+10,5)
        if arch == 0:
            plank(x-a-8,t-7,x+a+8,5)
    else:
        for u,y in [(x-a-4,t+a),(x+a+4,t+a),(x,t-4),(x,b+4)]:
            diamond(u,y,4,EDGE)
            diamond(u,y,3,GOLD)
            diamond(u-1,y-1,1,LEMON)


def plank(l, y, r, d=5):
    box(l,y,r,y+d,EDGE)
    box(l+2,y+1,r-2,y+d-1,WOOD)
    h(l+1,r-1,y+1,SUN)
    h(l+3,l+8,y+2,OAK)


def shelf(l,y,r):
    for x in (l+9,r-9):
        poly(EDGE,(x-4,y+5),(x+4,y+5),(x,y+13),(x-3,y+13))
        v(x-2,y+6,y+11,WOOD)
    plank(l,y,r)


def leaves(x,y,dx,dy,bright=True):
    a,b = x+dx,y+dy
    w = 3 if dx >= 0 else -3
    poly(PINE,(x,y),(x+dx//2+w,y+dy//2-2),(a,b),
         (x+dx//2-w,y+dy//2+2))
    line(LEAF,(x,y),(x+dx//2,y+dy//2),(a,b),w=2)
    if bright:
        line(LIME,(x-1,y),(x+dx//2-1,y+dy//2),(a-1,b-1))


def bunch(x,y,flower=0,drop=8):
    v(x,y,y+drop,EDGE)
    y += drop
    for dx in (-3,-1,2,4):
        line(PINE,(x+dx,y-4+dx%2),(x,y+2))
    for dx,dy in [(8,10),(-7,12),(3,17),(-2,15),(6,14),(-9,9),(-4,10)]:
        leaves(x,y,dx,dy,dx<3)
    box(x-3,y-1,x+3,y+2,EDGE)
    h(x-2,x+2,y,GOLD)
    h(x-2,x,y,LEMON)
    if flower:
        for dx,dy in [(-7,10),(-2,14),(4,11)]:
            motif(x+dx-2,y+dy,[".a.a.","abbaa",".abac","acba.",".aa..","..a.."],
                  {"a": PLUM if flower==PINK else LEAF, "b": flower, "c": WHITE})


def plant(x,y,bloom=False):
    for dx,dy in [(13,-17),(-6,-23),(4,-25),(-13,-16),(6,-19),(-4,-16),
                  (-14,-10),(14,-9)]:
        leaves(x,y-6,dx,dy,dx<5)
    if bloom:
        for dx,dy in [(-7,-23),(2,-27),(8,-21)]:
            motif(x+dx-2,y+dy-2,[".ww.","wwgww",".www.","..w.."],{"w":WHITE,"g":GOLD})
    poly(EDGE,(x-9,y-10),(x+9,y-10),(x+6,y-1),(x-6,y-1))
    poly(COPPER,(x-7,y-9),(x+5,y-9),(x+3,y-2),(x-5,y-2))
    box(x-10,y-12,x+10,y-9,EDGE)
    box(x-9,y-11,x+8,y-10,WOOD)
    h(x-8,x-1,y-11,SUN)
    v(x-5,y-7,y-5,SUN)
    h(x-3,x+2,y-3,BRICK)


def bottle(x,y,r,color,kind=0):
    """Round phial, square tincture bottle, or wide labelled jar."""
    top = y-2*r+1
    neck = 4 if kind==2 else 2
    shoulder = top if kind else top+1
    box(x-neck-1,top-5,x+neck+1,top+3,SLATE)
    box(x-neck,top-5,x+neck,top+2,MIST)
    box(x-neck-1,top-6,x+neck+1,top-4,EDGE)
    box(x-neck,top-6,x+neck,top-5,SUN)
    h(x-neck-1,x+neck+1,top-3,CREAM)
    for i,c in enumerate((SLATE,MIST,color)):
        a = r-i
        if not kind:
            oval(x,y-r-1,a,a,c)
        else:
            bevel(x-a,shoulder+i,x+a,y-1-i,max(1,3-i),c)
    box(x-r+2,top+2,x+r-2,top+3,MIST)
    h(x-r+3,x-1,top+2,WHITE)
    if r >= 6:
        v(x-r+3,top+4,top+6,WHITE)
        h(x-r+3,x-r+4,top+4,WHITE)
        h(x+1,x+2,y-4,MIST)
    if kind == 2:
        box(x-r+3,y-8,x+r-3,y-5,CREAM)
        h(x-2,x+1,y-7,WOOD)


def books(x,y):
    for i,(w,d,c) in enumerate([(5,17,PINE),(6,21,BRICK),(4,19,WOOD),(6,16,SLATE)]):
        s = 4 if i==3 else 0
        poly(EDGE,(x,y-1),(x+s,y-d),(x+s+w,y-d),(x+w,y-1))
        poly(c,(x+1,y-2),(x+s+1,y-d+1),(x+s+w-1,y-d+1),(x+w-1,y-2))
        h(x+s+1,x+s+w-2,y-d+3,SUN)
        h(x+1,x+w-2,y-5,SUN)
        x += w+1


def lamp(x,y,hook):
    v(x,hook,y,EDGE)
    box(x-2,hook-2,x+2,hook+1,EDGE)
    h(x-1,x+1,hook-1,GOLD)
    oval(x,y+9,7,9,EDGE)
    oval(x,y+9,5,8,GOLD)
    oval(x-1,y+8,4,7,LEMON)
    box(x-3,y+4,x-2,y+10,WHITE)
    for b in (y,y+16):
        bevel(x-7,b-1,x+7,b+2,1,EDGE)
        h(x-4,x+2,b,COPPER)
    diamond(x,y+20,2,EDGE)

def apothecary(l,y,cols,rows):
    r = l+19*cols+4
    box(l,y,r,y+rows*13+3,EDGE)
    for i in range(cols):
        for j in range(rows):
            x,b = l+2+i*19,y+2+j*13
            box(x,b,x+17,b+11,WOOD)
            h(x,x+17,b,OAK)
            box(x+6,b+4,x+11,b+7,EDGE)
            h(x+7,x+10,b+4,GOLD)
            h(x+7,x+9,b+5,SUN)
    plank(l-2,y-4,r+2,4)
    plank(l-2,y+rows*13+2,r+2,4)


def fireplace(x):
    # Copper fume hood and a brick-lined alcove behind the cauldron.
    box(x-19,0,x+19,30,EDGE)
    box(x-17,0,x+17,30,WOOD)
    box(x-15,0,x-10,30,COPPER)
    for y in (5,20):
        plank(x-21,y,x+21,4)
    poly(EDGE,(x-19,23),(x+19,23),(x+45,57),(x-45,57))
    poly(BRICK,(x-17,25),(x+17,25),(x+42,56),(x-42,56))
    poly(COPPER,(x-15,25),(x+10,25),(x+23,56),(x-39,56))
    poly(SUN,(x-13,25),(x-9,25),(x-24,55),(x-35,55))
    diamond(x,41,10,EDGE)
    diamond(x,41,8,WOOD)
    diamond(x,41,5,GOLD)
    diamond(x,41,3,COPPER)
    box(x-43,57,x+43,120,EDGE)
    for j in range(7):
        for i in range(5):
            l = x-42+i*21-(10 if j%2 else 0)
            a,b = max(l,x-42),min(l+19,x+42)
            if b > a:
                bevel(a,61+10*j,b,69+10*j,1,OAK)
                h(a+1,b-1,62+10*j,WALL)
    for a,c in [(33,WOOD),(31,EDGE),(28,DARK)]:
        oval(x,98,a,a-5,c)
        box(x-a,98,x+a,120,c)
    for i in range(3):
        y = 101+i*8
        for u in range(-28-8*(i%2),28,18):
            a,b = max(-28,u),min(28,u+16)
            bevel(x+a,y,x+b,y+6,1,EDGE)
            h(x+a+1,x+b-1,y+6,BRICK)
    plank(x-47,55,x+47,7)


def garden_vine(x,y,sign,length):
    for i in range(length):
        u = x+sign*(i*8)
        b = y+(i%4)*2
        line(PINE,(u,b),(u+sign*8,y+(i+1)%4*2),w=2)
        leaves(u,b,sign*7,8+i%3*3,i%2==0)
        if i%3 == 0:
            for j in range(3+i%4):
                a = u+j%2*2
                t = b+j*5
                line(PINE,(a,t),(u+2-j%2*2,t+5))
                leaves(a,t,(-1)**j*6,7,j%2==0)
        else:
            oval(u,b+1,5,4,LEAF)
            oval(u-2,b,3,2,LIME)
        if i%3==1:
            motif(u-2,b+7,[".ww.","wgww",".ww."],{"w":WHITE,"g":GOLD})


def arched_room():
    wall(94,[111,312],[(-53,12),(-32,21),(80,20),(107,7)])
    window(55,17,36,84,32,2,1,51)
    plank(107,8,315,6)
    for x,d,f in [(127,8,0),(150,15,PINK),(174,8,0)]:
        bunch(x,14,f,d)
    shelf(197,35,298)
    books(205,35)
    bottle(246,35,8,SKY)
    bottle(262,35,6,RED,1)
    plant(283,35,True)
    shelf(221,71,297)
    for x,r,c,k in [(234,7,LEAF,2),(251,7,BRICK,2),(277,9,PINK,0)]:
        bottle(x,71,r,c,k)


def village():
    wall(92,[77,243],[(-38,23),(-7,6),(167,30),(205,9)])
    window(160,19,66,77,0,4,2,46)
    for x in (0,249):
        shelf(x-2,34,x+72)
        shelf(x-2,71,x+72)
    bottle(10,34,7,RED,1)
    bottle(28,34,8,SKY)
    books(43,34)
    plant(18,71,True)
    bottle(43,71,8,LEAF,2)
    bottle(61,71,6,GOLD,1)
    books(256,34)
    bottle(299,34,9,PINK)
    for i,c in enumerate((BRICK,LEAF,SLATE)):
        bottle(264+i*19,71,8,c,2)
    for x in (76,244):
        bunch(x,14,PINK if x==76 else 0,15)
    plant(107,79)


def loft():
    wall(99,[5,192,307],[(-43,12),(-23,28),(69,25),(100,8)])
    beam((-7,50),(86,-10),13)
    beam((193,-9),(327,43),14)
    beam((192,49),(235,8),9)
    window(76,16,36,88,-1,2,3,52)
    plank(120,8,199,5)
    bunch(135,13,CREAM,10)
    bunch(160,13,0,20)
    bunch(181,13,PINK,9)
    apothecary(203,65,5,2)
    books(210,61)
    bottle(252,61,9,LEAF,1)
    bottle(272,61,7,SKY)
    bottle(288,61,5,RED,1)
    lamp(21,48,33)


def forge():
    wall(96,[7,124,220],[(-56,9),(-28,26),(59,35)])
    for x in (40,92):
        window(x,20,18,80,19,1,4 if x==40 else 5,50)
    shelf(137,34,207)
    bottle(151,34,7,BRICK,1)
    bottle(168,34,8,SKY)
    books(180,34)
    bunch(155,39,0,10)
    bunch(180,39,PINK,17)
    bunch(198,39,CREAM,8)
    fireplace(269)


def conservatory():
    wall(91,[315],[(143,26),(181,11)])
    window(97,6,113,81,0,6,5,39)
    for x in (22,97,216):
        upright(x)
    plank(-3,4,225,5)
    garden_vine(5,4,1,8)
    garden_vine(210,4,-1,6)
    for x in (21,48,173,198):
        plant(x,83,x in (21,173))
    shelf(235,39,304)
    plant(251,39,True)
    bottle(278,39,9,SKY)
    bottle(294,39,5,LEAF,1)
    for x,f,d in [(245,0,8),(268,CREAM,16),(291,PINK,8)]:
        bunch(x,44,f,d)


def tower():
    wall(98,[102,217],[(-38,28),(-3,8),(43,23)])
    for x in (0,224):
        box(x,0,x+95,73,EDGE)
        for i in range(8):
            box(x+12*i,0,x+12*i+10,73,WOOD)
        plank(x,33,x+95,5)
        apothecary(x-2,72,5,2)
    books(7,33)
    books(38,33)
    bottle(81,33,8,GOLD)
    for i,c in enumerate((PINK,SKY,LEAF)):
        bottle(15+i*21,68,8,c,2)
    books(67,68)
    plant(243,33,True)
    bottle(271,33,7,RED,1)
    bottle(290,33,9,AQUA)
    books(233,68)
    books(262,68)
    bottle(304,68,7,LEAF)
    window(159,13,37,84,33,3,6,46)
    for x in (102,217):
        bunch(x,13,CREAM,9)
    lamp(103,56,45)
    lamp(216,56,45)

def table(style):
    box(0,117,319,179,INK)
    box(0,119,319,149,WOOD)
    h(0,319,119,SUN)
    for y in (127,141):
        h(0,319,y,EDGE)
        h(0,319,y+1,OAK)
    for x,y,w in [(3,122,18),(65,125,13),(133,122,14),(208,145,18),
                  (61,147,17),(187,124,17),(305,131,12),(119,146,20),
                  (26,144,13),(78,133,12),(221,135,10),(8,145,6)]:
        h(x,x+w,y,OAK)
        h(x+w+3,x+w+5,y,OAK)
    box(0,150,319,153,EDGE)
    h(0,319,150,SUN)
    h(0,319,151,OAK)
    box(0,156,319,179,WOOD)
    h(0,319,156,EDGE)
    face = closed_drawer()
    for x in (23,122,221):
        if style in (2,3,6) or x == 122:
            im.paste(face,(x,158),face)
        else:
            box(x,159,x+75,179,EDGE)
            box(x+2,161,x+73,179,WOOD)
            h(x+2,x+73,161,OAK)
            for i in range(1,4):
                v(x+18*i,161,179,EDGE)
                v(x+18*i+1,162,179,OAK)
    for x in (11,110,209,308):
        box(x-5,156,x+5,179,EDGE)
        box(x-3,157,x+3,179,WOOD)
        v(x-3,157,179,OAK)
        if style in (3,4,6):
            diamond(x,165,3,DARK)
            diamond(x,165,2,GOLD)
            h(x-1,x,164,LEMON)


def board():
    def slab(x,y,c):
        poly(c,(x+6,y),(x+49,y),(x+53,y+2),(x+56,y+13),
             (x+53,y+15),(x+2,y+15),(x,y+13),(x+3,y+2))
    slab(17,130,EDGE)
    bevel(5,131,28,139,2,INK)
    bevel(6,132,26,137,1,SUN)
    h(7,22,132,CREAM)
    box(8,134,11,135,DARK)
    slab(13,128,INK)
    slab(13,125,INK)
    box(16,138,66,142,INK)
    box(16,139,66,141,BRICK)
    h(17,55,139,COPPER)
    poly(CREAM,(20,126),(62,126),(65,128),(67,137),(15,137),(17,128))
    poly(SUN,(20,127),(62,127),(65,129),(67,137),(16,137),(18,129))
    h(16,66,138,WOOD)
    for x,y,w in [(21,129,11),(36,129,4),(54,130,8),(19,135,6),(41,135,16)]:
        h(x,x+w,y,OAK)
    h(21,34,127,WALL)
    h(18,25,133,WALL)


def flame(x,y,small=False):
    rows = [
        ".......r.....",
        "......ro.....",
        "......ro.....",
        ".....roor....",
        "...r.rogr....",
        "...rroggor.r.",
        "..roogggorro.",
        ".rooggyggoro.",
        ".roggyygggorr",
        ".roggyyyggor.",
        "..rogywyggor.",
        "...rogyygor..",
        "....roooor..."]
    if small:
        rows = ["....r...","...ro.r.","..rogro.","rrogggo.","roggygor",".ogywgo.",".roggor."]
    motif(x-len(rows[0])//2,y-len(rows)+1,rows,
          dict(r=BRICK,o=ORANGE,g=GOLD,y=LEMON,w=WHITE))


def stove(metal):
    x = 112
    oval(x+4,142,23,4,EDGE)
    bevel(x-17,137,x+17,145,3,INK)
    bevel(x-15,138,x+15,143,2,DARK)
    bevel(x-18,123,x+18,142,4,INK)
    bevel(x-16,124,x+16,140,3,IRON if metal else WINE)
    bevel(x-16,124,x+12,139,3,SLATE if metal else BRICK)
    box(x-14,128,x-12,135,STEEL if metal else COPPER)
    h(x-12,x+10,140,EDGE)
    bevel(x-9,128,x+9,141,3,INK)
    bevel(x-7,130,x+7,140,2,DARK)
    flame(x,140,True)
    bevel(x-21,118,x+21,126,3,INK)
    bevel(x-19,119,x+19,124,2,SLATE)
    oval(x,121,16,2,NIGHT)
    h(x-15,x+12,125,IRON)
    h(x-15,x-6,119,MIST)
    for dx in (-15,-6,5,14):
        box(x+dx-2,116,x+dx+1,122,INK)
        h(x+dx-1,x+dx,117,STEEL)
        v(x+dx-1,118,120,IRON)


def rack(iron):
    shade, body, glint = (IRON,SLATE,STEEL) if iron else (EDGE,WOOD,SUN)
    for x in (164,214):
        bevel(x-6,138,x+11,144,2,EDGE)
        bevel(x-7,134,x+7,143,2,INK)
        bevel(x-5,135,x+5,141,1,shade)
        box(x-4,135,x+4,139,body)
        h(x-4,x+3,135,glint)
        h(x-4,x,139,glint)
        bevel(x-3,94,x+3,138,1,INK)
        box(x-2,95,x+2,136,shade)
        box(x-2,96,x,136,body)
        v(x-2,96,134,glint)
    bevel(156,98,222,104,1,INK)
    box(157,99,221,102,shade)
    box(158,99,220,101,body)
    h(158,219,99,glint)
    for x in (164,214):
        diamond(x,101,2,DARK)
        diamond(x,101,1,GOLD)
        h(x-1,x,100,LEMON)
    for x in (174,184,194,204):
        motif(x-2,97,[".dd..","dggd.","dydg.","..dg.","..dg.","..dg.",
                      "..dg.","..dg.","..dg.","d.dg.","ygdg.",".dd.."],
              dict(d=DARK,g=GOLD,y=LEMON))


def hearth(stone):
    x = 270
    oval(x+4,142,35,6,EDGE)
    oval(x,137,34,10,INK)
    oval(x,134,34,10,INK)
    oval(x,134,32,8,DARK)
    dark,body,light = (SLATE,STEEL,MIST) if stone else (EDGE,BRICK,COPPER)
    for u,y in [(-27,132),(-16,128),(-4,127),(8,127),(20,129),(28,133),
                (-28,138),(28,138),(-19,141),(19,141),(-7,142),(6,142)]:
        bevel(x+u-6,y-3,x+u+6,y+4,2,INK)
        bevel(x+u-5,y-2,x+u+5,y+3,1,dark)
        bevel(x+u-5,y-2,x+u+4,y+1,1,body)
        h(x+u-4,x+u+1,y-2,light)
    for dx in (-1,1):
        line(INK,(x+dx*15,131),(x-dx*13,137),w=7)
        line(EDGE,(x+dx*15,131),(x-dx*13,137),w=5)
        oval(x-dx*13,137,3,3,DARK)
        oval(x-dx*13,136,2,2,COPPER)
        h(x-dx*13-1,x-dx*13,136,EDGE)
    flame(x-8,135,True)
    flame(x+9,135,True)
    flame(x,137)
    for u in (x-22,x+22):
        bevel(u-3,116,u+3,136,1,INK)
        box(u-2,118,u,134,IRON)
        v(u-2,119,128,SLATE)
    bevel(x-29,116,x+29,122,2,INK)
    box(x-27,117,x+27,120,IRON)
    oval(x,118,24,2,INK)
    h(x-25,x+22,121,SLATE)
    h(x-25,x-12,117,STEEL)
    for u in (x-19,x+19):
        box(u-3,113,u+3,119,INK)
        box(u-2,114,u+1,117,IRON)
        h(u-2,u+1,114,STEEL)


def save(image, path):
    validate_palette(image,P)
    image.save(path)
    with Image.open(path) as check:
        validate_palette(check,P)
        if check.size != image.size or check.tobytes() != image.tobytes():
            raise ValueError(path)
        cells = check.resize((check.width//2,check.height//2),NEAREST)
        if cells.resize(check.size,NEAREST).tobytes() != check.tobytes():
            raise ValueError(f"Broken 2x2 block in {path}")
        print(f"PASS {path.name}  {check.width}x{check.height}  "
              f"{len(check.getcolors())}/32 palette colors  opaque  2x2 OK")


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    preview = Image.new("RGB",(1920,720))
    for i,scene in enumerate((arched_room,village,loft,forge,conservatory,tower)):
        scene()
        table(i+1)
        board()
        stove(i in (1,4,5))
        rack(i in (3,5))
        hearth(i in (0,3,4))
        output = im.resize((640,360),NEAREST)
        save(output,OUT / f"candidate_{i+1}.png")
        preview.paste(output,(640*(i%3),360*(i//3)))
    save(preview,OUT / "preview.png")


if __name__ == "__main__":
    main()
