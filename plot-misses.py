import argparse
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import StrMethodFormatter


def save_plot(gaps, edges, title, output, ticks=None):
    figure, axis = plt.subplots(figsize=(7.5, 4.5))
    counts, _, _ = axis.hist(gaps, bins=edges, color="#1f77b4", edgecolor="white", linewidth=0.4)
    axis.set_xlim(edges[0], edges[-1])
    if ticks is not None:
        axis.set_xticks(ticks)
    axis.xaxis.set_major_formatter(StrMethodFormatter("{x:,.0f}"))
    axis.yaxis.set_major_formatter(StrMethodFormatter("{x:,.0f}"))
    axis.set_xlabel("Time between misses (ns)", fontsize=12)
    axis.set_ylabel("Number of intervals", fontsize=12)
    axis.set_title(title, fontsize=14)
    axis.tick_params(labelsize=11)
    figure.tight_layout()
    figure.savefig(output, dpi=400)
    plt.close(figure)
    return int(sum(counts))


def main():
    parser = argparse.ArgumentParser(
        description="Plot the full range and a 0 to 64 ns view of consecutive cache-miss gaps."
    )
    parser.add_argument("log", type=Path, help="Spike and SystemC miss log")
    parser.add_argument("output", type=Path, help="Full plot PNG path. The second plot adds -zoom to the name.")
    args = parser.parse_args()

    with args.log.open(encoding="utf-8") as log:
        timestamps = [
            int(line.split()[1]) for line in log if line.startswith("MISS ")
        ]
    if len(timestamps) < 2:
        parser.error("the log must contain at least two MISS timestamps")

    gaps = [current - previous for previous, current in zip(timestamps, timestamps[1:])]
    if min(gaps) < 0:
        parser.error("MISS timestamps must be in simulation order")

    width = 500
    end = (max(gaps) // width + 1) * width
    full_edges = range(0, end + 1, width)
    full_count = save_plot(gaps, full_edges, "All miss intervals", args.output)

    zoom_output = args.output.with_name(f"{args.output.stem}-zoom{args.output.suffix}")
    zoom_edges = [ns - 0.5 for ns in range(66)]
    zoom_count = save_plot(gaps, zoom_edges, "Miss intervals from 0 to 64 ns", zoom_output, range(0, 65, 8))

    print(f"Full histogram: {full_count:,} intervals in 500 ns bins.")
    print(f"Zoom histogram: {zoom_count:,} intervals from 0 to 64 ns in 1 ns bins.")


if __name__ == "__main__":
    main()
