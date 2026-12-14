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

# Timed (SDF) GLS for one SKU and corner (V18-SYS-11): GLS_SDF is the
# Pre-layout PrimeTime SDF of that SKU, GLS_DELAY max (ssg) or min (ffg).
GLS_DELAY ?= max
.PHONY: v18-gls-sdf v18-signoff-spyglass v18-soc-reset-ref
v18-gls-sdf:
	$(PYTHON) asic/gls/scripts/run_gls.py --sku "$(GLS_SKU)" --cell-model "$(GLS_CELL_MODEL)" \
		--out-dir "$(GLS_OUT)" --vcs "$(VCS)" --sdf "$(GLS_SDF)" --delay "$(GLS_DELAY)" \
		$(if $(GLS_HANDOFF),--handoff "$(GLS_HANDOFF)")

# SpyGlass lint/CDC/RDC with the reviewed waivers (V18-SYS-06/07).
# SG_TOP=ip checks thermo5_asic_tx_top, SG_TOP=parent the reference parent.
SG_SKU ?= ef1
SG_TOP ?= parent
SG_OUT ?= runs/v18_signoff_sg_$(shell date +%Y%m%d_%H%M%S)
v18-signoff-spyglass:
	@mkdir -p "$(SG_OUT)"
	cd "$(SG_OUT)" && THERMO5_SG_SKU=$(SG_SKU) THERMO5_SG_TOP=$(SG_TOP) \
		sg_shell -tcl $(CURDIR)/asic/integration/run_thermo5_signoff_spyglass.tcl > sg.log 2>&1

# ASIC RTL smoke through the reference SoC parent reset (V18-SYS-07).
SOC_RESET_SEEDS ?= 16
v18-soc-reset-ref:
	SOC_RESET_SEEDS=$(SOC_RESET_SEEDS) PYTHON=$(PYTHON) integration/tests/run_thermo5_asic_smoke.sh ef1 "$(V15_OUT)/parent_ef1" parent
	SOC_RESET_SEEDS=$(SOC_RESET_SEEDS) PYTHON=$(PYTHON) integration/tests/run_thermo5_asic_smoke.sh mash11 "$(V15_OUT)/parent_mash11" parent

# V1.9 C reference driver: host unit test (gcc) and VCS DPI-C regression.
V19_SW_OUT ?= runs/v19_sw_driver_$(shell date +%Y%m%d_%H%M%S)
v19-sw-unit:
	$(MAKE) -C sw/thermo5_driver test

v19-sw-quality:
	$(MAKE) -C sw/thermo5_driver quality

v19-sw-regression: v19-sw-unit
	$(PYTHON) verification/regression/run_v19_sw_driver.py "$(V19_SW_OUT)"

# ---------------------------------------------------------------------------
# V1.9 unified DV entry points. Each target wraps an existing runner; the
# version-named targets above stay as aliases for documents that cite them.
# Output goes to DV_OUT (a new directory under runs/ by default).
DV_OUT ?= runs/dv_$(shell date +%Y%m%d_%H%M%S)
DV_BASELINE ?= runs/v19_refactor_baseline
DV_REV ?= HEAD
URG ?= $(if $(VCS_HOME),$(VCS_HOME)/bin/urg,urg)

.PHONY: dv-help dv-check dv-regression dv-random dv-sw dv-formal dv-checker \
	dv-coverage dv-equivalence dv-signoff dv-stimulus

dv-help:
	@echo "make dv-check        Static gates: DV inventory, ai-native maps, V1.8 traceability, V1.9 testpoints, unit tests"
	@echo "make dv-regression   78-case dual-SKU product base plus supplementary cases (VCS, URG)"
	@echo "make dv-random       Five-family product campaign on the dv-regression builds (DV_SEEDS per family)"
	@echo "make dv-sw           V1.9 C-driver host checks and 160-run DPI-C regression"
	@echo "make dv-formal       Scoped production-RTL formal proofs (VC Formal)"
	@echo "make dv-checker      Checker qualification: stimulus and scoreboard mutation, fault injection, PA sampling"
	@echo "make dv-stimulus     Stimulus integrity qualification on real UVM drivers and pin monitors"
	@echo "make dv-coverage     Approved V1.8 exclusions in strict URG mode on a dv-regression run"
	@echo "make dv-equivalence  Refactor gate against DV_BASELINE for DV_REV"
	@echo "make dv-signoff      dv-check, dv-regression, dv-coverage, dv-sw and dv-checker"

dv-check:
	$(PYTHON) tools/dv/build_dv_inventory.py --check
	$(PYTHON) tools/dv/build_ai_native_docs.py --check
	$(PYTHON) tools/hw/audit_v18_vplan_traceability.py --check --no-write
	$(PYTHON) tools/hw/check_v19_testpoints.py
	$(PYTHON) tools/hw/build_v110_evidence_manifest.py --check
	$(MAKE) --no-print-directory v15-infrastructure

dv-regression:
	@mkdir -p "$(DV_OUT)"
	$(PYTHON) verification/regression/run_v18_product_refresh.py "$(abspath $(DV_OUT))/base"
	cd verification/regression && $(PYTHON) run_supplementary_cases.py "$(abspath $(DV_OUT))/supplementary" \
		--build-root "$(abspath $(DV_OUT))/base" --urg "$(URG)"

DV_SEEDS ?= 5
dv-random:
	@test -d "$(DV_OUT)/base" || { echo "ERROR: set DV_OUT to a dv-regression output"; exit 2; }
	$(PYTHON) verification/regression/run_product_scenarios.py "$(abspath $(DV_OUT))/campaign" \
		--build-root "$(abspath $(DV_OUT))/base" --seeds-per-family $(DV_SEEDS) --jobs 8

dv-sw: v19-sw-quality
	$(PYTHON) verification/regression/run_v19_sw_driver.py "$(abspath $(DV_OUT))/sw"

dv-formal:
	@mkdir -p "$(DV_OUT)"
	$(PYTHON) verification/formal/run_thermo5_scoped_formal.py --out-dir "$(abspath $(DV_OUT))/formal"

dv-stimulus:
	$(PYTHON) verification/regression/run_stimulus_integrity_qualification.py "$(abspath $(DV_OUT))/checker/stimulus"

dv-checker: dv-stimulus
	@mkdir -p "$(DV_OUT)"
	$(MAKE) -C verification/uvm/sim thermo5-unified-scoreboard-mutation-vcs PYTHON=$(PYTHON) \
		THERMO5_OUT="$(abspath $(DV_OUT))/checker/mutation"
	$(PYTHON) verification/uvm/sim/run_thermo5_fault_detection_vcs.py --out-dir "$(abspath $(DV_OUT))/checker/fault"
	$(PYTHON) verification/regression/run_v18_pa_sample_qualification.py "$(abspath $(DV_OUT))/checker/pa_sample"

dv-coverage:
	@test -d "$(DV_OUT)/base" || { echo "ERROR: set DV_OUT to a dv-regression output"; exit 2; }
	$(PYTHON) tools/dv/check_adjusted_coverage.py "$(DV_BASELINE)/base" "$(DV_OUT)/base" \
		"$(DV_OUT)/coverage" --urg "$(URG)"

dv-equivalence:
	tools/dv/run_refactor_equivalence.sh "$(DV_BASELINE)" "$(DV_OUT)" "$(DV_REV)"

dv-signoff: dv-check
	$(MAKE) --no-print-directory dv-regression DV_OUT="$(DV_OUT)"
	$(MAKE) --no-print-directory dv-coverage DV_OUT="$(DV_OUT)"
	$(MAKE) --no-print-directory dv-sw DV_OUT="$(DV_OUT)"
	$(MAKE) --no-print-directory dv-checker DV_OUT="$(DV_OUT)"
