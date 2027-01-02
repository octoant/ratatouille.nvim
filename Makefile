ifeq ($(shell uname -s),Darwin)
	UNAME ?= MACOS
else
	UNAME ?= LINUX
endif

.DEFAULT_GOAL := build

.PHONY: build
build: format

################################################################################
# Tests
################################################################################

NVIM ?= nvim
FILTER ?=

.PHONY: test

test: parsers
	$(NVIM) --headless --clean -u NONE -l tests/run.lua $(FILTER)

################################################################################
# Parsers
################################################################################

PARSERS_DIR := deps/parsers

TREESITTER_VERSION := main
TREESITTER_TAR := nvim-treesitter-$(TREESITTER_VERSION).tar.gz
TREESITTER_URL_BASE := https://github.com/nvim-treesitter/nvim-treesitter/archive/refs/heads
TREESITTER_URL := $(TREESITTER_URL_BASE)/$(TREESITTER_VERSION).tar.gz
TREESITTER := deps/nvim-treesitter

.INTERMEDIATE: $(TREESITTER_TAR)
$(TREESITTER_TAR):
	curl -fsSL -o $@ $(TREESITTER_URL)

$(TREESITTER): $(TREESITTER_TAR)
	mkdir -p $@
	tar -xzf $< -C $@ --strip-components 1

.PHONY: treesitter parsers

treesitter: $(TREESITTER)

parsers: treesitter
	$(NVIM) --headless --clean -u NONE -l tests/parsers.lua $(TREESITTER) $(PARSERS_DIR)

################################################################################
# Stylua
################################################################################

STYLUA_SOURCES := $(shell git ls-files --cached --others --exclude-standard '*.lua')

STYLUA_PLATFORM_MACOS := macos-aarch64
STYLUA_PLATFORM_LINUX := linux-x86_64
STYLUA_PLATFORM := $(STYLUA_PLATFORM_$(UNAME))

STYLUA_VERSION := v2.7.0
STYLUA_ZIP := stylua-$(STYLUA_PLATFORM).zip
STYLUA_URL_BASE := https://github.com/JohnnyMorganz/StyLua/releases/download
STYLUA_URL := $(STYLUA_URL_BASE)/$(STYLUA_VERSION)/$(STYLUA_ZIP)
STYLUA := deps/stylua-$(STYLUA_VERSION)/stylua

.INTERMEDIATE: $(STYLUA_ZIP)
$(STYLUA_ZIP):
	curl -fsSL -o $@ $(STYLUA_URL)

$(STYLUA): $(STYLUA_ZIP)
	mkdir -p $(dir $@)
	unzip $< -d $(dir $@)

.PHONY: stylua format format-check

stylua: $(STYLUA)

format: stylua
	$(STYLUA) $(STYLUA_SOURCES)

format-check: stylua
	$(STYLUA) --check $(STYLUA_SOURCES)
