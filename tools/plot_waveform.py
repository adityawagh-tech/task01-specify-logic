"""Draw outputs/waveform.png from outputs/dump.vcd (run from the project folder)."""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

names = ["clk", "reset", "enable", "input_a", "input_b", "y"]
ids, data, t = {}, {n: [] for n in names}, 0.0
for line in open("outputs/dump.vcd"):
    p = line.split()
    if not p:
        continue
    if p[0] == "$var" and p[4] in names and p[4] not in ids.values():
        ids[p[3]] = p[4]
    elif line[0] == "#":
        t = int(line[1:]) / 1000  # ps to ns
    elif line[0] in "01xz" and line[1:].strip() in ids:
        data[ids[line[1:].strip()]].append((t, line[0]))

end = t
fig, ax = plt.subplots(figsize=(14, 5.6), dpi=150)
for row, n in enumerate(names):
    base = (len(names) - 1 - row) * 1.5
    pts = [(a, v) for a, v in data[n] if a < end]
    colour = "#c0392b" if n == "y" else "#1f4e79"
    for i, (a, v) in enumerate(pts):
        b = pts[i + 1][0] if i + 1 < len(pts) else end
        if v == "x":
            ax.fill_between([a, b], base, base + 1, color="#bbbbbb")
            continue
        ax.plot([a, b], [base + int(v)] * 2, color=colour, lw=1.8)
        if i + 1 < len(pts):
            ax.plot([b, b], [base + int(v), base + int(pts[i + 1][1])], color=colour, lw=1.8)
    ax.text(-2, base + 0.4, n, ha="right", va="center", family="monospace", fontsize=11)

for edge in range(5, int(end), 10):
    ax.axvline(edge, color="#999999", ls=":", lw=0.7)
top = len(names) * 1.5
for k in range(16):
    ax.text(15 + 10 * k, top, f"T{k + 1:02d}", ha="center", fontsize=9)
ax.text(180, top, "reset check", ha="center", fontsize=9)

ax.set_xlim(0, end)
ax.set_ylim(-0.3, top + 0.5)
ax.set_yticks([])
ax.set_xticks(range(0, int(end) + 1, 10))
ax.set_xlabel("time (ns)")
for side in ("left", "right", "top"):
    ax.spines[side].set_visible(False)
ax.set_title("controller: 16 practice cases, then reset asserted between clock edges")
plt.tight_layout()
plt.savefig("outputs/waveform.png")
