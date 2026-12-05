V15_OUT ?= $(CURDIR)/runs/v15_round1/local
PYTHON ?= python3.12

.PHONY: v15-asic-smoke v15-ef1-asic-smoke v15-mash11-asic-smoke v15-core-regression v15-infrastructure
v15-asic-smoke: v15-ef1-asic-smoke v15-mash11-asic-smoke

v15-ef1-asic-smoke:
	PYTHON=$(PYTHON) integration/tests/run_thermo5_asic_smoke.sh ef1 "$(V15_OUT)/ef1"

v15-mash11-asic-smoke:
	PYTHON=$(PYTHON) integration/tests/run_thermo5_asic_smoke.sh mash11 "$(V15_OUT)/mash11"

v15-core-regression:
	$(MAKE) -C verification/uvm/sim dsm-v13-ef1-regression dsm-v13-ef1-axil-config DSM_V13_OUT="$(V15_OUT)/core_ef1" PYTHON=$(PYTHON)
	$(MAKE) -C verification/uvm/sim dsm-v13-mash11-product-regression dsm-v13-mash11-axil-config dsm-v13-mash11-axil-stop-restart DSM_V13_OUT="$(V15_OUT)/core_mash11" PYTHON=$(PYTHON)

v15-infrastructure:
	$(PYTHON) -m unittest discover -s tests/infrastructure
	$(PYTHON) -m unittest discover -s tools/hw/tests

GLS_SKU ?= ef1

.PHONY: v18-gls-inputs
v18-gls-inputs:
	$(PYTHON) asic/release_inputs.py --stage gls --sku "$(GLS_SKU)"
