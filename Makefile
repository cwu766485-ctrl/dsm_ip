V15_OUT ?= $(CURDIR)/runs/v15_round1/local
PYTHON ?= python3.12

.PHONY: v15-asic-smoke v15-ef1-asic-smoke v15-mash11-asic-smoke v15-core-regression v15-infrastructure \
	v19-sw-unit v19-sw-quality v19-sw-regression
v15-asic-smoke: v15-ef1-asic-smoke v15-mash11-asic-smoke

v15-ef1-asic-smoke:
	PYTHON=$(PYTHON) integration/tests/run_thermo5_asic_smoke.sh ef1 "$(V15_OUT)/ef1"

v15-mash11-asic-smoke:
	PYTHON=$(PYTHON) integration/tests/run_thermo5_asic_smoke.sh mash11 "$(V15_OUT)/mash11"

v15-core-regression:
	$(MAKE) -C verification/uvm/sim dsm-v13-ef1-regression dsm-v13-ef1-axil-config DSM_V13_OUT="$(V15_OUT)/core_ef1" PYTHON=$(PYTHON)
	$(MAKE) -C verification/uvm/sim dsm-v13-mash11-product-regression dsm-v13-mash11-axil-config dsm-v13-mash11-axil-stop-restart DSM_V13_OUT="$(V15_OUT)/core_mash11" PYTHON=$(PYTHON)

v15-infrastructure:
	@mkdir -p runs
	$(PYTHON) -m unittest discover -s tests/infrastructure
	$(PYTHON) -m unittest discover -s tools/hw/tests

GLS_SKU ?= all

.PHONY: v18-gls-inputs
v18-gls-inputs:
	@set -e; set -- "$(GLS_SKU)"; \
	if [ "$$1" = all ]; then set -- ef1 mash11; fi; \
	for sku do $(PYTHON) asic/release_inputs.py --stage gls --allow-candidate --sku "$$sku"; done

GLS_OUT ?= $(CURDIR)/runs/v18_gls
GLS_HANDOFF ?=
VCS ?= vcs

.PHONY: v18-gls v18-baseline-audit
v18-gls:
	$(PYTHON) asic/gls/scripts/run_gls.py --sku "$(GLS_SKU)" --cell-model "$(GLS_CELL_MODEL)" \
		--out-dir "$(GLS_OUT)" --vcs "$(VCS)" $(if $(GLS_HANDOFF),--handoff "$(GLS_HANDOFF)")

v18-baseline-audit:
	$(PYTHON) asic/gls/scripts/audit_baseline.py --cell-model "$(GLS_CELL_MODEL)" \
		--output "$(GLS_OUT)/baseline.json" $(if $(GLS_HANDOFF),--handoff "$(GLS_HANDOFF)")

# V1.9 C reference driver: host unit test (gcc) and VCS DPI-C regression.
V19_SW_OUT ?= runs/v19_sw_driver_$(shell date +%Y%m%d_%H%M%S)
v19-sw-unit:
	$(MAKE) -C sw/thermo5_driver test

v19-sw-quality:
	$(MAKE) -C sw/thermo5_driver quality

v19-sw-regression: v19-sw-unit
	$(PYTHON) verification/regression/run_v19_sw_driver.py "$(V19_SW_OUT)"
