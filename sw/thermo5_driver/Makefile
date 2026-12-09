# Host build and unit test for the Thermo5 reference driver.
CC ?= gcc
CFLAGS ?= -std=c99 -O2 -g -Wall -Wextra -Werror -pedantic
OUT ?= build

.PHONY: test clean
test: $(OUT)/test_thermo5_drv
	$(OUT)/test_thermo5_drv

$(OUT)/test_thermo5_drv: thermo5_drv.c thermo5_drv.h thermo5_hal.h thermo5_regs.h tests/test_thermo5_drv.c
	@mkdir -p $(OUT)
	$(CC) $(CFLAGS) -I. thermo5_drv.c tests/test_thermo5_drv.c -o $@

clean:
	rm -rf $(OUT)
