"""Courbe de couleurs film exacte de Blender (AgX, contraste moyen-fort) en table 3D. python lut.py SORTIE"""
import bpy, sys, os, numpy as np
N = 40; DST = sys.argv[1]; s = bpy.context.scene; s.render.engine = 'CYCLES'; v = s.view_settings; v.view_transform = 'AgX'; v.look = 'AgX - Medium High Contrast'; v.exposure = .5
g = (np.arange(N)/(N-1)); L = 2.**(g*17-11)-2.**-11; b, gg, r = np.meshgrid(L, L, L, indexing='ij')   # x=r, y=v, z=b
im = bpy.data.images.new("l", N*N, N, float_buffer=True); a = np.zeros((N, N*N, 4), 'f4'); a[..., 3] = 1
for k in range(N): a[:, k*N:(k+1)*N, 0] = r[k]; a[:, k*N:(k+1)*N, 1] = gg[k]; a[:, k*N:(k+1)*N, 2] = b[k]
im.colorspace_settings.name = 'Linear Rec.709'; im.pixels.foreach_set(a.ravel()); im.update(); s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_depth = '16'; p = DST+"/_lut.png"; im.save_render(p, scene=s)
j = bpy.data.images.load(p); j.colorspace_settings.name = 'Non-Color'; o = np.empty(N*N*N*4, 'f4'); j.pixels.foreach_get(o); o = o.reshape(N, N*N, 4); t = np.stack([o[:, k*N:(k+1)*N] for k in range(N)]); os.remove(p)
t[..., 3] = 1; t.astype('<f2').tofile(f"{DST}/lut_{N}.rgbah"); i = int(round((np.log2(.18+2.**-11)+11)/17*(N-1))); print("gris moyen", t[i, i, i], "noir", t[0, 0, 0], "blanc", t[-1, -1, -1])
