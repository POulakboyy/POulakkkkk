"""L'oeuf qui s'ecrase : la coquille qui cede, puis le mou qui s'etale. python sons_oeufs.py DOSSIER"""
import os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sons.py")).read(); exec(src[:src.index("for i in range(5):   # pas sur parquet")])
rng = np.random.default_rng(77)
for i in range(4):
    v = rng.uniform(.85, 1.15); x = seq([(0, bruit(.03, 1800*v, 9000, 190), .7), (.004*v, bruit(.05, 900, 5200, 110), .5), (.006, bruit(.16, 90, 620*v, 34, .002), 1.3), (.03, bruit(.22, 260, 1500*v, 21, .012), .55), (.07*v, bruit(.12, 400, 2200, 40, .01), .28), (.13*v, bruit(.10, 350, 1800, 46, .01), .16)], .4)
    ecrire(f"flac{i}", x, .6)
