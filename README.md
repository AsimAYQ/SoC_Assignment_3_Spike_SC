# COE407 Homework 3

This project measures the time between data cache misses in the MESS pointer chase test using Spike and SystemC.

## Run with Docker

Run these commands from this folder.

```bash
docker build -t coe407-hw3-submission .
docker run -t --name coe407-hw3-run coe407-hw3-submission
docker cp coe407-hw3-run:/opt/hw3/miss-histogram.png .
docker cp coe407-hw3-run:/opt/hw3/miss-histogram-zoom.png .
docker cp coe407-hw3-run:/opt/hw3/misses.log .
```

Look for `Done walking!` when MESS finishes. The container then makes both plots. Keep `-t` so the program runs in a terminal, like it did for the saved results.

## Results

The test used a 1 MiB pointer array and a 16 KiB data cache with four ways and 64 bytes per line.

- 85,648 data cache misses
- 85,647 intervals between misses
- Most common interval was 24 ns, seen 33,954 times

The [full histogram](results/miss-histogram.png) shows all 85,647 gaps in 500 ns bins. The [zoom histogram](results/miss-histogram-zoom.png) shows the 55,464 gaps from 0 to 64 ns in 1 ns bins. Both use a linear x-axis. The [saved log](results/misses.log) contains the original timestamps.

## What I changed

- I started with Spike's `ci-tests/testlib.cc` example and ran Spike in a SystemC thread. I added a 1 ns wait before each instruction to model a 1 GHz clock.
- I renamed the pointer array and removed the board's profiling calls so the SiFive MESS test could build and run on Spike through `pk`.
- I changed Spike to log the current SystemC time whenever a data cache access misses.
- `plot-misses.py` subtracts consecutive miss timestamps and plots the gaps at two scales.

The Dockerfile lists the exact source versions used for the build.
