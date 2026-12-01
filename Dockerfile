FROM ubuntu:24.04

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential ca-certificates device-tree-compiler git \
        g++-riscv64-linux-gnu python3-matplotlib wget \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/hw3

COPY spike-systemc.patch .
RUN git clone https://github.com/riscv-software-src/riscv-isa-sim.git /tmp/riscv-isa-sim \
    && cd /tmp/riscv-isa-sim \
    && git checkout 6e18887745c63f33048e4be3d880c65a72aad0df \
    && git submodule update --init --recursive \
    && git apply /opt/hw3/spike-systemc.patch \
    && mkdir build \
    && cd build \
    && ../configure \
    && make -j4 \
    && make install \
    && rm -rf /tmp/riscv-isa-sim

RUN wget -O /tmp/systemc.tar.gz https://www.accellera.org/images/downloads/standards/systemc/systemc-2.3.3.tar.gz \
    && tar -xf /tmp/systemc.tar.gz -C /tmp \
    && mkdir /tmp/systemc-2.3.3/build \
    && cd /tmp/systemc-2.3.3/build \
    && ../configure --prefix=/usr/local --with-unix-layout \
    && make \
    && make install \
    && ldconfig \
    && rm -rf /tmp/systemc-2.3.3 /tmp/systemc.tar.gz

RUN git clone https://github.com/riscv-software-src/riscv-pk.git /tmp/riscv-pk \
    && cd /tmp/riscv-pk \
    && git checkout 9c61d29846d8521d9487a57739330f9682d5b542 \
    && mkdir build \
    && cd build \
    && ../configure --host=riscv64-linux-gnu \
    && make

COPY mess-spike.patch .
RUN mess_path=CPU/Actual-hardware/RISC-V/SiFive-HiFive-Unmatched-FU740-C000/mess/src/ptr_chase \
    && git clone --filter=blob:none --sparse https://github.com/bsc-mem/Mess-benchmark.git /tmp/mess \
    && cd /tmp/mess \
    && git checkout bdf1beb8f7619e7bdff5b5a58f2dc78a6bd1830a \
    && git sparse-checkout set "$mess_path" \
    && git apply /opt/hw3/mess-spike.patch \
    && cd "$mess_path" \
    && make -B array CACHE_LINE=128 PTRCHASE_ARRAY_SIZE=1048576 \
    && make -B ptr_chase CC='riscv64-linux-gnu-g++ -static' CACHE_LINE=128 PTRCHASE_ARRAY_SIZE=1048576 PTRCHASE_NUM_INSTRUCTIONS=8192 PTRCHASE_NUM_ITERATIONS=128 \
    && cp ptr_chase array.dat /opt/hw3 \
    && rm -rf /tmp/mess

COPY spike-run.cpp plot-misses.py ./
RUN c++ spike-run.cpp -o spike-run -lriscv -lsystemc

CMD ["sh", "-c", "./spike-run /tmp/riscv-pk/build/pk ./ptr_chase 2> misses.log && python3 plot-misses.py misses.log miss-histogram.png"]
