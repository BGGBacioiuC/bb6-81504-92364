# Used inside the pinned verify/ directory after building Individual62.vo.
# Every .vo below is produced by coqc in this checkout.
.DELETE_ON_ERROR:
.PHONY: loop build full serial
COQC = coqc -q -Q . BusyCoq
CHK = coqchk -silent -bytecode-compiler yes -Q . BusyCoq
NUMBERS = 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 \
          17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32
TRACES = $(addprefix BB6PairTrace,$(NUMBERS))
VO = $(addsuffix .vo,$(TRACES))

BB6PairLoop.vo: BB6PairLoop.v Individual62.vo
	$(COQC) $<
BB6PairEngine.vo: BB6PairEngine.v BB6PairLoop.vo
	$(COQC) $<
BB6PairSound.vo: BB6PairSound.v BB6PairEngine.vo
	$(COQC) $<
BB6PairEnds.vo: BB6PairEnds.v BB6PairSound.vo
	$(COQC) $<
BB6PairTrace%.vo: BB6PairTrace%.v BB6PairEngine.vo
	$(COQC) $<
BB6Pair.vo: BB6Pair.v BB6PairEnds.vo $(VO)
	$(COQC) $<
PairAudit.vo: PairAudit.v BB6Pair.vo
	$(COQC) $<

loop: BB6PairLoop.vo
	$(CHK) BusyCoq.BB6PairLoop
build: PairAudit.vo
serial: build
	$(CHK) BusyCoq.PairAudit

# Each branch is checked recursively. After all of them pass, check the
# composition module and the statement audit without repeating the 32 runs.
%.checked: %.vo
	$(CHK) BusyCoq.$*
	@touch $@
full: build BB6PairEnds.checked $(addsuffix .checked,$(TRACES))
	$(CHK) -norec BusyCoq.BB6Pair
	$(CHK) -norec BusyCoq.PairAudit
