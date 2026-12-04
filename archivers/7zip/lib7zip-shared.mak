# Shared 7z extract-only library (C SDK objects from 7-Zip source).
# Invoked from 7zip-mingw-build.mak install target; paths are relative to the build dir.

O ?= _o
SRC_C ?= C
CC ?= gcc
RM ?= rm -f

LOCAL_FLAGS = -DZ7_PPMD_SUPPORT -DZ7_EXTRACT_ONLY

CFLAGS = -O2 -DNDEBUG -D_REENTRANT -D_FILE_OFFSET_BITS=64 -D_LARGEFILE_SOURCE \
	-Wall -Wextra -Werror -Wno-error=array-bounds $(LOCAL_FLAGS) -I$(SRC_C)

LDFLAGS = -shared -Wl,--export-all-symbols -Wl,--enable-auto-image-base

OBJS = \
	$(O)/Bcj2.o \
	$(O)/Bra.o \
	$(O)/Bra86.o \
	$(O)/BraIA64.o \
	$(O)/CpuArch.o \
	$(O)/Delta.o \
	$(O)/Lzma2Dec.o \
	$(O)/LzmaDec.o \
	$(O)/Ppmd7.o \
	$(O)/Ppmd7Dec.o \
	$(O)/7zAlloc.o \
	$(O)/7zArcIn.o \
	$(O)/7zBuf.o \
	$(O)/7zBuf2.o \
	$(O)/7zCrc.o \
	$(O)/7zCrcOpt.o \
	$(O)/7zDec.o \
	$(O)/7zFile.o \
	$(O)/7zStream.o

.PHONY: all clean

all: $(O)/lib7zip.dll $(O)/lib7zip.dll.a

$(O):
	mkdir -p $(O)

$(O)/lib7zip.dll: $(OBJS) | $(O)
	$(CC) $(LDFLAGS) -o $@ $(OBJS) -Wl,--out-implib=$(O)/lib7zip.dll.a

$(O)/lib7zip.dll.a: $(O)/lib7zip.dll

$(O)/%.o: $(SRC_C)/%.c | $(O)
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	-$(RM) -r $(O)
