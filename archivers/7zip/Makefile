# Carbide entry Makefile: prepare out-of-tree tree, delegate build/install to mingw-build/.

CB_RULES_DIR ?=
RULE_CATEGORY ?=
RULE_NAME ?=
SRC_ROOT ?=
BUILD_ROOT ?= $(CURDIR)

RULES_7ZIP_DIR := $(CB_RULES_DIR)/$(RULE_CATEGORY)/$(RULE_NAME)
MINGW_BUILD_MAK := $(RULES_7ZIP_DIR)/7zip-mingw-build.mak
LIB7ZIP_STATIC_MAK := $(RULES_7ZIP_DIR)/lib7zip-static.mak
LIB7ZIP_SHARED_MAK := $(RULES_7ZIP_DIR)/lib7zip-shared.mak

.PHONY: all install prepare

prepare:
	@test -n "$(SRC_ROOT)" || (echo "7zip prepare: SRC_ROOT is not set" >&2; exit 1)
	@test -n "$(CB_RULES_DIR)" || (echo "7zip prepare: CB_RULES_DIR is not set" >&2; exit 1)
	rm -rf mingw-build
	mkdir -p mingw-build
	cp -r "$(SRC_ROOT)/CPP" "$(SRC_ROOT)/C" mingw-build/
	cp "$(MINGW_BUILD_MAK)" mingw-build/Makefile

all: prepare
	@$(MAKE) MAKEFLAGS= -C mingw-build -f Makefile all \
		CC="$(CC)" CXX="$(CXX)" WINDRES="$(WINDRES)" JOBS="$(JOBS)" \
		CARBIDE_LINKAGE="$(CARBIDE_LINKAGE)"

install:
	@test -d mingw-build/CPP || (echo "7zip install: mingw-build tree missing; run make all first" >&2; exit 1)
	@$(MAKE) MAKEFLAGS= -C mingw-build -f Makefile install \
		CC="$(CC)" CXX="$(CXX)" WINDRES="$(WINDRES)" JOBS="$(JOBS)" \
		HOST="$(HOST)" VERSION="$(VERSION)" \
		DESTDIR="$(DESTDIR)" PREFIX="$(PREFIX)" \
		SRC_ROOT="$(SRC_ROOT)" BUILD_ROOT="$(BUILD_ROOT)" \
		LIB7ZIP_STATIC_MAK="$(LIB7ZIP_STATIC_MAK)" \
		LIB7ZIP_SHARED_MAK="$(LIB7ZIP_SHARED_MAK)" \
		CB_CROSS_PREFIX_DIR="$(CB_CROSS_PREFIX_DIR)" \
		CB_PREFIX_DIR="$(CB_PREFIX_DIR)" \
		CB_HOST_TOOLS_PREFIX="$(CB_HOST_TOOLS_PREFIX)" \
		CARBIDE_LINKAGE="$(CARBIDE_LINKAGE)"
