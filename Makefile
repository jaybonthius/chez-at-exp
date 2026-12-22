SCHEME ?= scheme
RACKET ?= racket
CAP ?=
TEST_DIR ?= ../chez-test
LANG_DIR ?= ../chez-lang
LEVEL ?= 2
OBJ := build/o$(LEVEL)
DEPENDENCIES := $(TEST_DIR)/build/obj/src:$(LANG_DIR)/build/obj/src
LIBDIRS := src::$(OBJ)/src:tests/lib::$(OBJ)/tests/lib:$(DEPENDENCIES)
TESTS := $(sort $(wildcard tests/*-test.sps))

.PHONY: deps build test compare record bench clean $(TESTS:%=run/%)

deps:
	$(MAKE) -C $(TEST_DIR) SCHEME=$(SCHEME) CAP='$(CAP)' build
	$(MAKE) -C $(LANG_DIR) SCHEME='$(CAP) $(SCHEME)' build

# Phony so that Chez, which tracks what each object was built against,
# decides what is stale.
build:
	$(CAP) $(SCHEME) -q --libdirs $(DEPENDENCIES) --script build.ss $(LEVEL) $(OBJ)

# chez-test reports a failure on standard error and still exits 0, so a test
# file that writes there fails.
test: $(TESTS:%=run/%)

$(TESTS:%=run/%): run/%: build
	@err=$$(mktemp); \
	$(CAP) $(SCHEME) --libdirs '$(LIBDIRS)' --program ./$(OBJ)/$(*:.sps=.so) 2> $$err; \
	status=$$?; cat $$err >&2; \
	if [ $$status -ne 0 ] || [ -s $$err ]; then rm -f $$err; echo "FAIL $*" >&2; exit 1; fi; \
	rm -f $$err

# DOCUMENTS names folders whose files with EXTENSION, written with the
# command character ◊, are compared too.
DOCUMENTS ?=
EXTENSION ?= pm
COUNT ?= 30000
SEED ?= 1

compare: build
	mkdir -p build/compare
	$(CAP) $(RACKET) tests/compare.rkt compare $(COUNT) $(SEED) $(EXTENSION) $(DOCUMENTS) > build/compare/racket.ss
	$(CAP) $(SCHEME) -q --libdirs '$(LIBDIRS)' --compile-imported-libraries --optimize-level $(LEVEL) \
	  --program tests/compare.sps build/compare/racket.ss

record:
	mkdir -p build/compare
	$(CAP) $(RACKET) tests/compare.rkt record 300 1 pm > build/compare/recorded.ss
	mv build/compare/recorded.ss tests/recorded.ss

# Level 3 removes Chez's safety checks, so its figures show what they cost.
bench:
	$(CAP) $(SCHEME) -q --script bench/bench.ss $(SCHEME) $(LANG_DIR)

clean:
	rm -rf build
