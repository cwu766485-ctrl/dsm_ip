// C++ consumer check: the public headers must compile as C++ and link
// against the C objects (extern "C" guards). Built by `make portability`.
#include "thermo5_drv.h"
#include "thermo5_hal.h"
#include "thermo5_regs.h"
#include "tx_basic.h"
#include <cstdio>
#include <cstring>

namespace {
struct FakeBus {
    uint32_t regs[64];
};

int write32(void *ctx, uint32_t offset, uint32_t value)
{
    static_cast<FakeBus *>(ctx)->regs[offset / 4] = value;
    return THERMO5_RESP_OKAY;
}

int read32(void *ctx, uint32_t offset, uint32_t *value)
{
    *value = static_cast<FakeBus *>(ctx)->regs[offset / 4];
    return THERMO5_RESP_OKAY;
}
}  // namespace

int main()
{
    FakeBus bus;
    std::memset(&bus, 0, sizeof bus);
    bus.regs[THERMO5_REG_IP_ID / 4] = THERMO5_IP_ID_VALUE;
    bus.regs[THERMO5_REG_TAPS / 4] = 1;
    bus.regs[THERMO5_COEFF_LO(THERMO5_C1_RE) / 4] = THERMO5_Q14_ONE;
    thermo5_hal_t hal = {};
    hal.ctx = &bus;
    hal.write32 = write32;
    hal.read32 = read32;
    thermo5_dev_t dev;
    thermo5_init_opts_t opts;
    thermo5_default_opts(&opts);
    opts.require_reset_image = 1;
    const int rc = thermo5_init(&dev, &hal, &opts);
    const int rc2 = thermo5_set_coeff_tap0(&dev, THERMO5_C3_IM, -5);
    uint32_t faults = 0;
    const int rc3 = thermo5_get_faults(&dev, &faults);
    const int rc4 = thermo5_recover(&dev);
    const bool ok = rc == THERMO5_OK && rc2 == THERMO5_OK &&
                    bus.regs[THERMO5_COEFF_LO(THERMO5_C3_IM) / 4] == 0xFFFBu &&
                    rc3 == THERMO5_E_NOTSUP && rc4 == THERMO5_E_NOTSUP;
    std::printf("C++ consumer: init %s, set_coeff %s, get_faults %s, recover %s: %s\n",
                thermo5_rc_name(rc), thermo5_rc_name(rc2), thermo5_rc_name(rc3),
                thermo5_rc_name(rc4), ok ? "PASS" : "FAIL");
    return ok ? 0 : 1;
}
