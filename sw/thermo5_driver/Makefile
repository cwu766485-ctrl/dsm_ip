# Host build, unit test, example application and software-quality checks
# for the Thermo5 reference driver.
CC ?= gcc
CXX ?= g++
CFLAGS ?= -std=c99 -O2 -g -Wall -Wextra -Werror -pedantic
OUT ?= build
VCS_HOME ?= /opt/Synopsys/vcs/V-2023.12-SP1

# Strict warning set for the shipped sources (driver, random firmware, the
# example application and the DPI glue). Tests build with CFLAGS.
STRICT = -std=c99 -O2 -Wall -Wextra -Werror -pedantic -Wconversion \
	-Wsign-conversion -Wshadow -Wcast-qual -Wstrict-prototypes \
	-Wmissing-prototypes -Wformat=2 -Wnull-dereference -Wduplicated-cond \
	-Wlogical-op -Wjump-misses-init -Wundef -Wswitch-enum -Wpointer-arith \
	-Wwrite-strings

SRCS = thermo5_drv.c thermo5_fw_random.c
HDRS = thermo5_drv.h thermo5_hal.h thermo5_regs.h thermo5_fw_random.h
MOCK = tests/thermo5_mock.c
PUBLIC_HDRS = thermo5_drv.h thermo5_hal.h thermo5_regs.h tx_basic.h
EXAMPLE = examples/tx_basic.c examples/tx_basic_host.c $(MOCK)
INC = -I. -Itests -Iexamples
# The unit test also drives the example application (bus-error policy).
UT = $(MOCK) examples/tx_basic.c tests/test_thermo5_drv.c

.PHONY: test example portability strict coverage memcheck mutation quality clean
test: $(OUT)/test_thermo5_drv
	$(OUT)/test_thermo5_drv

$(OUT)/test_thermo5_drv: $(SRCS) $(HDRS) $(UT) tests/thermo5_mock.h examples/tx_basic.h
	@mkdir -p $(OUT)
	$(CC) $(CFLAGS) $(INC) $(SRCS) $(UT) -o $@

# Example application on the register-level mock: three packets, a fault
# pin during packet 1, recovery, resume.
example: $(OUT)/tx_basic_host
	$(OUT)/tx_basic_host

$(OUT)/tx_basic_host: thermo5_drv.c $(HDRS) $(EXAMPLE) examples/tx_basic.h tests/thermo5_mock.h
	@mkdir -p $(OUT)
	$(CC) $(CFLAGS) $(INC) thermo5_drv.c $(EXAMPLE) -o $@

# Portability: every public header compiles on its own as C99 and as C++11,
# a C++ program links against the C objects, and the unit test and the
# example build and pass as 32-bit programs.
portability:
	@mkdir -p $(OUT)/port
	for h in $(PUBLIC_HDRS); do \
	  printf '#include "%s"\n' $$h > $(OUT)/port/only.c; \
	  $(CC) -std=c99 -Wall -Wextra -Werror -pedantic $(INC) -fsyntax-only $(OUT)/port/only.c || exit 1; \
	  $(CXX) -std=c++11 -Wall -Wextra -Werror -pedantic $(INC) -x c++ -fsyntax-only $(OUT)/port/only.c || exit 1; \
	done
	$(CC) $(CFLAGS) $(INC) -c thermo5_drv.c -o $(OUT)/port/drv.o
	$(CC) $(CFLAGS) $(INC) -c examples/tx_basic.c -o $(OUT)/port/tx_basic.o
	$(CXX) -std=c++11 -O2 -Wall -Wextra -Werror -pedantic $(INC) \
	  tests/cxx_api_check.cpp $(OUT)/port/drv.o $(OUT)/port/tx_basic.o -o $(OUT)/port/cxx_api_check
	$(OUT)/port/cxx_api_check
	$(CC) $(CFLAGS) -m32 $(INC) $(SRCS) $(UT) -o $(OUT)/port/test_m32
	$(OUT)/port/test_m32 > $(OUT)/port/test_m32.log
	tail -1 $(OUT)/port/test_m32.log
	$(CC) $(CFLAGS) -m32 $(INC) thermo5_drv.c $(EXAMPLE) -o $(OUT)/port/tx_basic_m32
	$(OUT)/port/tx_basic_m32 > $(OUT)/port/tx_basic_m32.log
	tail -1 $(OUT)/port/tx_basic_m32.log
	@echo "portability: headers self-contained (C99, C++11), C++ link, -m32 unit test and example PASS"

# The DPI glue needs svdpi.h; it is skipped when VCS is not installed.
strict:
	@mkdir -p $(OUT)
	for f in $(SRCS) examples/tx_basic.c; do $(CC) $(STRICT) $(INC) -c $$f -o $(OUT)/strict.o || exit 1; done
	@if [ -f $(VCS_HOME)/include/svdpi.h ]; then \
	  $(CC) $(STRICT) $(INC) -Idpi -I$(VCS_HOME)/include -c dpi/thermo5_dpi.c -o $(OUT)/strict.o; \
	  echo "strict warnings: driver, random firmware, example and DPI glue clean"; \
	else echo "strict warnings: driver, random firmware and example clean (svdpi.h not found, DPI glue skipped)"; fi

# Line and branch coverage of the driver, the random firmware and the example
# application from the unit test plus the example run (gcov). Objects shared
# by both programs live in one directory, so their counts add up.
COV_SHARED = thermo5_drv.c examples/tx_basic.c $(MOCK)
COV_INC = $(addprefix -I$(CURDIR)/,. tests examples)
coverage:
	@rm -rf $(OUT)/cov && mkdir -p $(OUT)/cov/sh $(OUT)/cov/ut $(OUT)/cov/ex
	for f in $(COV_SHARED); do $(CC) -std=c99 -O0 -g --coverage $(COV_INC) \
	  -c $(CURDIR)/$$f -o $(OUT)/cov/sh/$$(basename $$f .c).o || exit 1; done
	for f in thermo5_fw_random.c tests/test_thermo5_drv.c; do $(CC) -std=c99 -O0 -g --coverage \
	  $(COV_INC) -c $(CURDIR)/$$f -o $(OUT)/cov/ut/$$(basename $$f .c).o || exit 1; done
	$(CC) -std=c99 -O0 -g --coverage $(COV_INC) -c $(CURDIR)/examples/tx_basic_host.c \
	  -o $(OUT)/cov/ex/tx_basic_host.o
	$(CC) --coverage $(OUT)/cov/sh/*.o $(OUT)/cov/ut/*.o -o $(OUT)/cov/ut/test_cov
	$(CC) --coverage $(OUT)/cov/sh/*.o $(OUT)/cov/ex/*.o -o $(OUT)/cov/ex/example_cov
	cd $(OUT)/cov/ut && ./test_cov > test.log
	cd $(OUT)/cov/ex && ./example_cov > example.log
	cd $(OUT)/cov/sh && gcov -b -c -o . $(abspath thermo5_drv.c examples/tx_basic.c) > gcov.txt
	cd $(OUT)/cov/ut && gcov -b -c -o . $(abspath thermo5_fw_random.c) > gcov.txt
	@grep -h -A4 -E "^File '.*(thermo5_(drv|fw_random)|tx_basic)\.c'" $(OUT)/cov/sh/gcov.txt $(OUT)/cov/ut/gcov.txt

# Memory errors and leaks in the unit test and the example (valgrind memcheck).
memcheck: $(OUT)/test_thermo5_drv $(OUT)/tx_basic_host
	valgrind --error-exitcode=1 --leak-check=full --errors-for-leak-kinds=all \
	  --track-origins=yes -q $(OUT)/test_thermo5_drv
	valgrind --error-exitcode=1 --leak-check=full --errors-for-leak-kinds=all \
	  --track-origins=yes -q $(OUT)/tx_basic_host > /dev/null

mutation:
	python3 tests/mutate.py --cc $(CC)

quality: test example portability strict coverage memcheck mutation

clean:
	rm -rf $(OUT)
