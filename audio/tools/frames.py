"""A sheet of small pictures at given seconds. frames.py in.mkv out.jpg columns t1 t2 ..."""
import subprocess, sys, io
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
src, out, cols, times = sys.argv[1], sys.argv[2], int(sys.argv[3]), [float(t) for t in sys.argv[4:]]
rows = -(-len(times) // cols)
fig, axes = plt.subplots(rows, cols, figsize=(cols * 2.4, rows * 1.5), squeeze=False)
for ax in axes.flat: ax.axis("off")
for ax, t in zip(axes.flat, times):
    png = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(t), "-i", src, "-frames:v", "1", "-vf", "scale=320:-1", "-f", "image2pipe", "-c:v", "png", "-"], capture_output=True).stdout
    if png: ax.imshow(plt.imread(io.BytesIO(png)), aspect="auto")
    ax.set_title(f"{t:.1f}", fontsize=8, pad=1)
fig.subplots_adjust(0, 0, 1, .98, .01, .1); fig.savefig(out, dpi=80)
