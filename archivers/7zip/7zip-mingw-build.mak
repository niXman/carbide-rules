# Top-level 7-Zip mingw build (Format7zF + UI/Console) and carbide install layout.
# WINDRES (not RC) in carbide RULE_MAKE_VARS: RC=...-windres in MAKEFLAGS is misparsed as -w.

SHELL := /bin/bash

HOST ?=
VERSION ?=
DESTDIR ?=
PREFIX ?=
SRC_ROOT ?=
BUILD_ROOT ?=
LIB7ZIP_STATIC_MAK ?=
LIB7ZIP_SHARED_MAK ?=
CB_CROSS_PREFIX_DIR ?=
CB_PREFIX_DIR ?=
CB_HOST_TOOLS_PREFIX ?=

CARBIDE_LINKAGE ?= shared

# GCC 16 -Warray-bounds false positive on 7-Zip COM macros (SF#2604 / gcc PR 125743).
CFLAGS_WARN_GCC16 := -Wno-error=array-bounds

INSTALL_ROOT := $(DESTDIR)$(PREFIX)
DLL_PATH := CPP/7zip/Bundles/Format7zF/_o/7z.dll
EXE_PATH := CPP/7zip/UI/Console/_o/7z.exe
# UI/Console 7z.exe loads codecs from 7z.dll. Static ships Alone (7za) as 7z.exe.
STATIC_EXE_PATH := CPP/7zip/Bundles/Alone/_o/7za.exe
STATIC_BUILD := C-static
SHARED_BUILD := C-shared

.PHONY: all install

all:
ifeq ($(CARBIDE_LINKAGE),static)
	$(MAKE) MAKEFLAGS= -j$(JOBS) IS_MINGW=1 \
		CC="$(CC)" CXX="$(CXX)" RC="$(WINDRES)" \
		CFLAGS_WARN="$(CFLAGS_WARN_GCC16)" \
		LDFLAGS_STATIC_2=-static \
		-C CPP/7zip/Bundles/Alone -f makefile.gcc
else
	$(MAKE) MAKEFLAGS= -j$(JOBS) IS_MINGW=1 \
		CC="$(CC)" CXX="$(CXX)" RC="$(WINDRES)" \
		CFLAGS_WARN="$(CFLAGS_WARN_GCC16)" \
		LDFLAGS_STATIC_2= \
		-C CPP/7zip/Bundles/Format7zF -f makefile.gcc
	$(MAKE) MAKEFLAGS= -j$(JOBS) IS_MINGW=1 \
		CC="$(CC)" CXX="$(CXX)" RC="$(WINDRES)" \
		CFLAGS_WARN="$(CFLAGS_WARN_GCC16)" \
		LDFLAGS_STATIC_2= \
		-C CPP/7zip/UI/Console -f makefile.gcc
endif

install: all
	@test -n "$(SRC_ROOT)" || (echo "7zip install: SRC_ROOT is not set" >&2; exit 1)
	@test -n "$(INSTALL_ROOT)" || (echo "7zip install: INSTALL_ROOT is empty" >&2; exit 1)
	@mkdir -p \
		"$(INSTALL_ROOT)/bin" \
		"$(INSTALL_ROOT)/include/7zip" \
		"$(INSTALL_ROOT)/lib/pkgconfig" \
		"$(INSTALL_ROOT)/share/doc/7zip" \
		"$(INSTALL_ROOT)/share/licenses/7zip"
ifeq ($(CARBIDE_LINKAGE),static)
	@test -f "$(STATIC_EXE_PATH)" || (echo "7zip install: missing $(STATIC_EXE_PATH)" >&2; exit 1)
	install -m755 "$(STATIC_EXE_PATH)" "$(INSTALL_ROOT)/bin/7z.exe"
	@test -n "$(LIB7ZIP_STATIC_MAK)" || (echo "7zip install: LIB7ZIP_STATIC_MAK is not set" >&2; exit 1)
	rm -rf "$(STATIC_BUILD)"
	mkdir -p "$(STATIC_BUILD)"
	cp -r "$(SRC_ROOT)/C" "$(STATIC_BUILD)/C"
	cp "$(LIB7ZIP_STATIC_MAK)" "$(STATIC_BUILD)/Makefile"
	$(MAKE) MAKEFLAGS= -C "$(STATIC_BUILD)" -j$(JOBS) IS_MINGW=1 \
		CC="$(CC)" AR="$(HOST)-ar"
	install -m644 "$(STATIC_BUILD)/_o/lib7zip.a" "$(INSTALL_ROOT)/lib/lib7zip.a"
	cp "$(SRC_ROOT)/C/"*.h "$(INSTALL_ROOT)/include/7zip/"
	find "$(SRC_ROOT)/CPP/7zip" -type f \
		\( -name '*.h' -o -name '*.hpp' -o -name '*.inc' \) -print0 | \
	while IFS= read -r -d '' hdr; do \
		install -D -m644 "$$hdr" \
			"$(INSTALL_ROOT)/include/7zip/$${hdr#$(SRC_ROOT)/CPP/7zip/}"; \
	done
	@{ \
		echo 'prefix=$${pcfiledir}/../..'; \
		echo 'exec_prefix=$${prefix}'; \
		echo 'libdir=$${prefix}/lib'; \
		echo 'includedir=$${prefix}/include/7zip'; \
		echo ''; \
		echo 'Name: lib7zip'; \
		echo 'Description: 7-Zip C SDK static library (lib7zip.a)'; \
		echo 'Version: $(VERSION)'; \
		echo 'Libs: -L$${libdir} -l7zip -lole32 -loleaut32 -luuid -ladvapi32 -luser32 -lshell32'; \
		echo 'Cflags: -I$${includedir}'; \
	} > "$(INSTALL_ROOT)/lib/pkgconfig/lib7zip.pc"
else
	@test -f "$(DLL_PATH)" || (echo "7zip install: missing $(DLL_PATH)" >&2; exit 1)
	@test -f "$(EXE_PATH)" || (echo "7zip install: missing $(EXE_PATH)" >&2; exit 1)
	@test -n "$(LIB7ZIP_SHARED_MAK)" || (echo "7zip install: LIB7ZIP_SHARED_MAK is not set" >&2; exit 1)
	install -m755 "$(DLL_PATH)" "$(INSTALL_ROOT)/bin/7z.dll"
	install -m755 "$(EXE_PATH)" "$(INSTALL_ROOT)/bin/7z.exe"
	rm -rf "$(SHARED_BUILD)"
	mkdir -p "$(SHARED_BUILD)"
	cp -r "$(SRC_ROOT)/C" "$(SHARED_BUILD)/C"
	cp "$(LIB7ZIP_SHARED_MAK)" "$(SHARED_BUILD)/Makefile"
	$(MAKE) MAKEFLAGS= -C "$(SHARED_BUILD)" -j$(JOBS) IS_MINGW=1 \
		CC="$(CC)"
	install -m755 "$(SHARED_BUILD)/_o/lib7zip.dll" "$(INSTALL_ROOT)/bin/lib7zip.dll"
	install -m644 "$(SHARED_BUILD)/_o/lib7zip.dll.a" "$(INSTALL_ROOT)/lib/lib7zip.dll.a"
	cp "$(SRC_ROOT)/C/"*.h "$(INSTALL_ROOT)/include/7zip/"
	find "$(SRC_ROOT)/CPP/7zip" -type f \
		\( -name '*.h' -o -name '*.hpp' -o -name '*.inc' \) -print0 | \
	while IFS= read -r -d '' hdr; do \
		install -D -m644 "$$hdr" \
			"$(INSTALL_ROOT)/include/7zip/$${hdr#$(SRC_ROOT)/CPP/7zip/}"; \
	done
	@{ \
		echo 'prefix=$${pcfiledir}/../..'; \
		echo 'exec_prefix=$${prefix}'; \
		echo 'libdir=$${prefix}/lib'; \
		echo 'includedir=$${prefix}/include/7zip'; \
		echo ''; \
		echo 'Name: lib7zip'; \
		echo 'Description: 7-Zip C SDK DLL (lib7zip.dll)'; \
		echo 'Version: $(VERSION)'; \
		echo 'Libs: -L$${libdir} -l7zip -lole32 -loleaut32 -luuid -ladvapi32 -luser32 -lshell32'; \
		echo 'Cflags: -I$${includedir}'; \
	} > "$(INSTALL_ROOT)/lib/pkgconfig/lib7zip.pc"
endif
	if [ -d "$(SRC_ROOT)/DOC" ]; then \
		cp -r "$(SRC_ROOT)/DOC/." "$(INSTALL_ROOT)/share/doc/7zip/"; \
		install -m644 \
			"$(SRC_ROOT)/DOC/copying.txt" \
			"$(SRC_ROOT)/DOC/License.txt" \
			"$(SRC_ROOT)/DOC/unRarLicense.txt" \
			"$(INSTALL_ROOT)/share/licenses/7zip/" 2>/dev/null || true; \
	fi
