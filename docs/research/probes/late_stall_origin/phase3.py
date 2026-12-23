import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
from phase import rayleigh
from phase2 import phases
import phase2
for P in (2.98, 3.02, 3.05, 3.07, 3.1, 3.13, 3.17):
    row = []
    for rk, side in (('f6a5', 'base'), ('f6a5', 'head'), ('56e4', 'base'), ('56e4', 'head'), ('c536', 'base'), ('c536', 'head')):
        ph = phases(rk, side, 4, P)
        R, mean, p = rayleigh(ph)
        row.append(f"{BUILDS[rk][side][:6]} R={R:.2f} p={p:.3f} ph={mean*P:.1f}")
    print(P, ' | '.join(row))
