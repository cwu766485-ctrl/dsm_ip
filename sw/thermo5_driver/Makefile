# Host build, unit test and software-quality checks for the Thermo5
# reference driver.
CC ?= gcc
CFLAGS ?= -std=c99 -O2 -g -Wall -Wextra -Werror -pedantic
OUT ?= build
VCS_HOME ?= /opt/Synopsys/vcs/V-2023.12-SP1

# Strict warning set for the shipped sources (driver, random firmware and the
# DPI glue). The unit test itself builds with CFLAGS.
STRICT = -std=c99 -O2 -Wall -Wextra -Werror -pedantic -Wconversion \
	-Wsign-conversion -Wshadow -Wcast-qual -Wstrict-prototypes \
	-Wmissing-prototypes -Wformat=2 -Wnull-dereference -Wduplicated-cond \
	-Wlogical-op -Wjump-misses-init -Wundef -Wswitch-enum -Wpointer-arith \
	-Wwrite-strings

SRCS = thermo5_drv.c thermo5_fw_random.c
HDRS = thermo5_drv.h thermo5_hal.h thermo5_regs.h thermo5_fw_random.h

.PHONY: test strict coverage memcheck mutation quality clean
test: $(OUT)/test_thermo5_drv
	$(OUT)/test_thermo5_drv

$(OUT)/test_thermo5_drv: $(SRCS) $(HDRS) tests/test_thermo5_drv.c
	@mkdir -p $(OUT)
	$(CC) $(CFLAGS) -I. $(SRCS) tests/test_thermo5_drv.c -o $@

# The DPI glue needs svdpi.h; it is skipped when VCS is not installed.
strict:
	@mkdir -p $(OUT)
	for f in $(SRCS); do $(CC) $(STRICT) -I. -c $$f -o $(OUT)/strict.o || exit 1; done
	@if [ -f $(VCS_HOME)/include/svdpi.h ]; then \
	  $(CC) $(STRICT) -I. -Idpi -I$(VCS_HOME)/include -c dpi/thermo5_dpi.c -o $(OUT)/strict.o; \
	  echo "strict warnings: driver, random firmware and DPI glue clean"; \
	else echo "strict warnings: driver and random firmware clean (svdpi.h not found, DPI glue skipped)"; fi

# Line and branch coverage of the driver and the random firmware from the
# host test (gcov).
coverage:
	@rm -rf $(OUT)/cov && mkdir -p $(OUT)/cov
	for f in $(SRCS) tests/test_thermo5_drv.c; do \
	  $(CC) -std=c99 -O0 -g --coverage -I$(CURDIR) -c $(CURDIR)/$$f -o $(OUT)/cov/$$(basename $$f .c).o || exit 1; done
	$(CC) --coverage $(OUT)/cov/*.o -o $(OUT)/cov/test_cov
	cd $(OUT)/cov && ./test_cov > test.log
	cd $(OUT)/cov && gcov -b -c -o . $(abspath $(SRCS)) > gcov.txt
	@grep -A4 -E "^File '.*thermo5_(drv|fw_random)\.c'" $(OUT)/cov/gcov.txt

# Memory errors and leaks in the host test (valgrind memcheck).
memcheck: $(OUT)/test_thermo5_drv
	valgrind --error-exitcode=1 --leak-check=full --errors-for-leak-kinds=all \
	  --track-origins=yes -q $(OUT)/test_thermo5_drv

mutation:
	python3 tests/mutate.py --cc $(CC)

quality: test strict coverage memcheck mutation

clean:
	rm -rf $(OUT)
