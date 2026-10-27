.PHONY: help build test check doctor inspect cache-import cache-show gui vm-plan
ifeq ($(OS),Windows_NT)
  BIN := target/debug/raidctl.exe
else
  BIN := target/debug/raidctl
endif
CARGO ?= cargo
INPUT ?= tests/fixtures/controller-empty.txt

help:
	@echo "build/test/check: offline Rust; doctor: local capabilities"
	@echo "inspect INPUT=report.txt; cache-import INPUT=report.txt"
	@echo "gui: current Windows panel; vm-plan: separate VM project"
	@echo "No target installs drivers, downloads packages or modifies RAID."

build:
	$(CARGO) build --frozen --offline
test:
	$(CARGO) test --frozen --offline
check: test
doctor: build
	"$(BIN)" doctor
inspect: build
	"$(BIN)" inspect "$(INPUT)"
cache-import: build
	"$(BIN)" cache-import "$(INPUT)"
cache-show: build
	"$(BIN)" cache-show
ifeq ($(OS),Windows_NT)
gui:
	powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/Start-Panel.ps1
vm-plan:
	powershell.exe -NoProfile -ExecutionPolicy Bypass -File ../vm-lab/scripts/New-Lab.ps1 -Profile Xpenology -PlanOnly
else
gui:
	@echo "Cross-platform GUI planned; the current WinForms GUI is Windows only."
vm-plan:
	@echo "See ../vm-lab/README.md; VMware generator currently runs on Windows."
endif
