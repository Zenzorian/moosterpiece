"""Yard layout in metres, measured from docs/yard_scheme.webp (44.8 px = 1 m).

Origin is the centre of the yard; x points east, z points south (Godot axes, north = -z), y is up.
"""
SUN_AZIMUTH, SUN_ELEVATION = 238.0, 42.0                # degrees, azimuth clockwise from north

YARD = (-17.5, -10.75, 17.5, 10.75)                     # x0, z0, x1, z1: 35 x 21.5 m
WALL_H = 0.95
GATE = (-17.5, -7.93, 1.84)                             # x, z centre, width (west wall)
ARCH = (15.0, -10.75, 2.9)                              # x centre, z, width (north wall)

PLATFORM = (-9.62, 0.38, -7.66, 1.2)                    # x0, x1, z centre, width: 10 x 1.2 m
RAMP = 2.2                                              # length of each ramp
SLOTS = [-8.37, -5.87, -3.37, -0.87]                    # slot centres, 2.5 m apart
STOOL = (-8.75, -6.37)
BUCKET = (-8.0, -6.37)
TRAY = (-10.38, -6.32)

BARN = (2.5, -10.75, 12.5, -4.25)                       # 10 x 6.5 m
STALLS_N = [4.17, 6.05, 7.93, 9.8]                      # x of stall centres along the north wall
STALLS_S = [6.05, 7.93, 9.8]
STALL = (1.27, 1.77)
AISLE_Z = -7.6

HOUSE = (2.5, 5.75, 12.5, 10.75)                        # 10 x 5 m
PORCH = (-0.27, 7.04, 2.5, 8.8)
BED_MAIN = (1.92, 3.67, 12.43, 5.06)                    # 10.5 x 1.4 m
BED_N = (0.67, 5.79, 1.88, 6.93)
BED_S = (0.67, 8.94, 1.88, 10.68)

TANK = (-16.25, 9.5, 0.87)                              # x, z, radius
PUMP = (-6.7, 9.74)
TROUGH = (-5.03, 9.74, 1.45, 0.62)
APPLE = (-4.31, 0.81, 2.69)                             # x, z, crown radius
BENCH = (-4.16, 1.6, 1.7, 0.56)

ORCHARD = [(-10.87, -19.56, 1.88), (-5.49, -19.0, 1.75), (-0.31, -19.25, 1.88), (5.63, -19.74, 1.88),
           (10.0, -19.25, 1.88), (-10.6, -13.56, 2.19), (-5.69, -13.8, 2.13), (0.31, -13.76, 2.07),
           (4.69, -13.76, 2.19), (9.87, -13.76, 2.19)]

# centre lines of trodden ground: (points, half width)
PATHS = [
    ([(-60, -9), (-40, -8.6), (-28, -8.2), (-17.5, -7.93), (-12, -7.7)], 1.0),                        # herd in
    ([(12.5, -7.5), (14, -7.7), (15, -9), (15, -14), (14.2, -16), (12, -16.6), (0, -16.6), (-14, -16.6),
      (-30, -16), (-60, -14)], .8),                                                                   # herd out
    ([(-14, -5.2), (-8.6, -5.4), (-1, -5.0), (2.2, -3.4)], 1.3),                                      # work strip
    ([(-9, -5), (-8.6, 0), (-7.4, 6), (-6.6, 9)], .75),                                               # stool - pump
    ([(-9.6, -5), (-12, 1), (-15.2, 8.2)], .75),                                                      # stool - tank
    ([(-.6, 7.9), (-4, 8), (-7, 7.6), (-14.6, 8.6)], .8),                                             # porch - pump - tank
    ([(-.6, 7.6), (-1, 3), (0, -2), (1.6, -4.4)], .7),                                                # porch - platform
]
# milk truck road: from the hills in the west, past the tank, and off to the south
ROAD = [(-48, 250), (-34, 180), (-22, 110), (-20.5, 60), (-21, 34), (-20.6, 18), (-20.2, 6), (-21.5, -4), (-27, -11), (-38, -14), (-52, -8),
        (-68, 6), (-90, 12), (-118, 2), (-150, -12), (-190, 0), (-240, 26), (-300, 40)]
ROAD_HALF = 1.5
