#include <riscv/sim.h>
#include <systemc.h>
#include <riscv/cachesim.h>
#include <riscv/mmu.h>

// Copied from spike main.
// TODO: This should really be provided in libriscv
static std::vector<std::pair<reg_t, abstract_mem_t*>> make_mems(const std::vector<mem_cfg_t> &layout)
{
  std::vector<std::pair<reg_t, abstract_mem_t*>> mems;
  mems.reserve(layout.size());
  for (const auto &cfg : layout) {
    mems.push_back(std::make_pair(cfg.get_base(), new mem_t(cfg.get_size())));
  }
  return mems;
}

SC_MODULE(Cpu)
{
    sim_t* sim = nullptr;
    int status = 0;

    SC_CTOR(Cpu)
    {
        SC_THREAD(run);
    }

    void run()
    {
        sim->set_step_wait([] {
            sc_core::wait(1, SC_NS);
            return true;
        });

        status = sim->run();
        sc_stop();
    }
};

int sc_main(int argc, char **argv) {
  cfg_t cfg;
  std::vector<device_factory_sargs_t> plugin_devices;

  if (argc != 3) {
    std::cerr << "Error: invalid arguments\n";
    exit(1);
  }
  std::vector<std::string> htif_args{argv[1] /* pk */,
                                     argv[2] /* executable */};
  debug_module_config_t dm_config;
  std::vector<std::pair<reg_t, abstract_mem_t*>> mems =
      make_mems(cfg.mem_layout);
  bool dtb_discovery=false;
  dcache_sim_t cache("64:4:64");
  sim_t sim(&cfg, false,
            mems,
            plugin_devices,
            dtb_discovery,
            htif_args,
            dm_config,
            nullptr,
            true,
            nullptr,
            false,
            nullptr,
            std::nullopt);
  Cpu cpu("cpu");
  cpu.sim = &sim;
  cache.set_miss_log([] {
    const auto time_ns = sc_core::sc_time_stamp().value()
                       / sc_core::sc_time(1, SC_NS).value();
    std::cerr << "MISS " << time_ns << '\n';
  });

sim.get_core(0)->get_mmu()->register_memtracer(&cache);
  sc_start();
  return cpu.status; 
}
