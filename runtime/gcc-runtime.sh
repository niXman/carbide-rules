#!/usr/bin/env bash

[[ -n "${RT_GCC_CROSS_RUNTIME_SH:+x}" ]] && return 0
RT_GCC_CROSS_RUNTIME_SH=1

source "$CB_RULES_DIR/runtime/pe-image-base.sh"

function rt_gcc_cross_die {
    cb_die "gcc-cross: $*" 1
}

function rt_gcc_cross_paths {
    local gcc_ver="${1:?gcc version required}"
    local gcc_rev=

    gcc_rev=$(cb_extract_rule_revision "$CB_RULES_DIR/toolchain/cross-c.pack")
    RT_GCC_CROSS_GCC_VER="$gcc_ver"
    RT_GCC_CROSS_TRIPLET="${CB_ID_TARGET:-x86_64-w64-mingw32}"
    RT_GCC_CROSS_BUILD_GCC="${CB_CROSS_BUILDS_DIR}/toolchain/gcc-${gcc_ver}-${gcc_rev}"
    RT_GCC_CROSS_LIBGCC_DIR="${RT_GCC_CROSS_BUILD_GCC}/${RT_GCC_CROSS_TRIPLET}/libgcc"
    RT_GCC_CROSS_LIBSTDCXX_DIR="${RT_GCC_CROSS_BUILD_GCC}/${RT_GCC_CROSS_TRIPLET}/libstdc++-v3"
    RT_GCC_CROSS_LIBGOMP_DIR="${RT_GCC_CROSS_BUILD_GCC}/${RT_GCC_CROSS_TRIPLET}/libgomp"
    RT_GCC_CROSS_PREFIX="${CB_CROSS_PREFIX_DIR}"
}

function rt_gcc_cross_export_path {
    export PATH="${RT_GCC_CROSS_PREFIX}/bin:${PATH}"
}

function rt_gcc_cross_libgcc_shlib_base {
    local shlib="${RT_GCC_CROSS_LIBGCC_DIR}/shlib"

    [[ -f "$shlib/libgcc_s_seh-1.dll" ]] && {
        echo libgcc_s_seh-1

        return 0
    }

    local f=
    for f in "$shlib"/libgcc_s_*.dll; do
        [[ -f "$f" ]] || continue
        basename "$f" .dll

        return 0
    done

    rt_gcc_cross_die "no libgcc_s *.dll in $shlib (need --enable-shared and libgcc built)"
}

function rt_gcc_cross_stage_cp {
    local stage="$1"
    local rel="$2"
    local src="$3"
    local mode="${4:-644}"
    local dest_prefix="${5:-}"
    local strip dest_rel="$rel"

    [[ -f "$src" ]] || rt_gcc_cross_die "missing: $src"
    if [[ -n "$dest_prefix" ]]; then
        strip="${dest_prefix#/}"
        dest_rel="${strip}/${rel}"
    fi
    mkdir -p "$(dirname "$stage/$dest_rel")" || rt_gcc_cross_die "can't create stage dir"
    install -m "$mode" "$src" "$stage/$dest_rel" || rt_gcc_cross_die "can't install $src"
}

function rt_gcc_cross_install_runtime_pe_dll {
    local src="$1"
    local name triplet ver

    [[ -f "$src" ]] || rt_gcc_cross_die "missing runtime dll: $src"
    name=$(basename "$src")
    triplet="$RT_GCC_CROSS_TRIPLET"
    ver="$RT_GCC_CROSS_GCC_VER"

    install -m755 "$src" "${RT_GCC_CROSS_PREFIX}/bin/$name" \
        || rt_gcc_cross_die "install $name to bin"
    mkdir -p "${RT_GCC_CROSS_PREFIX}/libexec/gcc/${triplet}/${ver}"
    install -m755 "$src" "${RT_GCC_CROSS_PREFIX}/libexec/gcc/${triplet}/${ver}/$name" \
        || rt_gcc_cross_die "install $name to libexec"

    case "$name" in
        libgcc_s*.dll)
            install -m755 "$src" "${RT_GCC_CROSS_PREFIX}/lib/gcc/${triplet}/$name" \
                || rt_gcc_cross_die "install $name to lib/gcc"
            ;;
        libstdc++-6.dll)
            install -m755 "$src" "${RT_GCC_CROSS_PREFIX}/lib/gcc/${triplet}/${ver}/$name" \
                || rt_gcc_cross_die "install $name to lib/gcc/$ver"
            ;;
    esac
}

function rt_gcc_cross_install_link_lib {
    local src="$1"
    local dest_rel="$2"
    local mode="${3:-644}"
    local dest="${RT_GCC_CROSS_PREFIX}/${dest_rel}"

    [[ -f "$src" ]] || rt_gcc_cross_die "missing link lib: $src"
    mkdir -p "$(dirname "$dest")" || rt_gcc_cross_die "can't create $(dirname "$dest")"
    install -m "$mode" "$src" "$dest" || rt_gcc_cross_die "install $dest_rel"
}

function rt_gcc_cross_relink_c_runtime_pe {
    local gcc_ver="${1:?gcc version required}"
    local jobs="${2:-$CB_BUILD_JOBS}"
    local pe_gcc libgcc_dir gcc_base

    rt_gcc_cross_paths "$gcc_ver"
    [[ -d "$RT_GCC_CROSS_LIBGCC_DIR" ]] \
        || rt_gcc_cross_die "libgcc not built (install cross-toolchain first)"
    rt_gcc_cross_export_path

    pe_gcc=$(pe_ldflags_imagebase "$PE_IMAGE_LIBGCC")
    libgcc_dir="$RT_GCC_CROSS_LIBGCC_DIR"
    gcc_base=$(rt_gcc_cross_libgcc_shlib_base)

    cb_safe_rm_f "$libgcc_dir/shlib/${gcc_base}.dll"
    (cd "$libgcc_dir" && \
        make libgcc_s.dll "SHLIB_PTHREAD_LDFLAG=$pe_gcc" -j"$jobs") \
        || rt_gcc_cross_die "relink libgcc_s.dll failed"

    rt_gcc_cross_install_runtime_pe_dll "$libgcc_dir/shlib/${gcc_base}.dll"

    [[ -f "${RT_GCC_CROSS_PREFIX}/${RT_GCC_CROSS_TRIPLET}/bin/libmcfgthread-2.dll" ]] && {
        rt_gcc_cross_install_runtime_pe_dll \
            "${RT_GCC_CROSS_PREFIX}/${RT_GCC_CROSS_TRIPLET}/bin/libmcfgthread-2.dll"
    }
}

function rt_gcc_cross_relink_cxx_runtime_pe {
    local gcc_ver="${1:?gcc version required}"
    local jobs="${2:-$CB_BUILD_JOBS}"
    local pe_std std_src

    rt_gcc_cross_paths "$gcc_ver"
    [[ -d "${RT_GCC_CROSS_LIBSTDCXX_DIR}/src" ]] \
        || rt_gcc_cross_die "libstdc++ not built (install cross-toolchain first)"
    rt_gcc_cross_export_path

    pe_std=$(pe_ldflags_imagebase "$PE_IMAGE_LIBSTDCXX")
    std_src="${RT_GCC_CROSS_LIBSTDCXX_DIR}/src"

    cb_safe_rm_f \
        "$std_src/.libs/libstdc++-6.dll" \
        "$std_src/libstdc++.la" \
        "$std_src/.libs/libstdc++.lai"
    (cd "$std_src" && \
        make libstdc++.la "LDFLAGS=$pe_std" "AM_LDFLAGS=$pe_std" -j"$jobs") \
        || rt_gcc_cross_die "relink libstdc++-6.dll failed"

    rt_gcc_cross_install_runtime_pe_dll "$std_src/.libs/libstdc++-6.dll"
}

function rt_gcc_cross_stage_c_runtime_shared {
    local stage="$1"
    local gcc_ver="${2:?gcc version required}"
    local dest_prefix="${3:?dest prefix required}"
    local gcc_base mcf_bin

    rt_gcc_cross_relink_c_runtime_pe "$gcc_ver"

    gcc_base=$(rt_gcc_cross_libgcc_shlib_base)
    rt_gcc_cross_stage_cp "$stage" "bin/${gcc_base}.dll" \
        "${RT_GCC_CROSS_LIBGCC_DIR}/shlib/${gcc_base}.dll" 755 "$dest_prefix"

    local libdir="lib/gcc/${RT_GCC_CROSS_TRIPLET}/${gcc_ver}"
    [[ -f "${RT_GCC_CROSS_LIBGCC_DIR}/libgcc.a" ]] \
        || rt_gcc_cross_die "libgcc.a not found in $RT_GCC_CROSS_LIBGCC_DIR"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libgcc.a" \
        "${RT_GCC_CROSS_LIBGCC_DIR}/libgcc.a" 644 "$dest_prefix"
    [[ -f "${RT_GCC_CROSS_LIBGCC_DIR}/libgcc_eh.a" ]] && \
        rt_gcc_cross_stage_cp "$stage" "${libdir}/libgcc_eh.a" \
            "${RT_GCC_CROSS_LIBGCC_DIR}/libgcc_eh.a" 644 "$dest_prefix"

    # Seed cross-prefix only; mcfgthread is its own target pack.
    mcf_bin="${RT_GCC_CROSS_PREFIX}/${RT_GCC_CROSS_TRIPLET}/bin/libmcfgthread-2.dll"
    [[ -f "$mcf_bin" ]] && rt_gcc_cross_install_runtime_pe_dll "$mcf_bin"
}

function rt_gcc_cross_stage_cxx_runtime_shared {
    local stage="$1"
    local gcc_ver="${2:?gcc version required}"
    local dest_prefix="${3:?dest prefix required}"
    local libs

    rt_gcc_cross_relink_cxx_runtime_pe "$gcc_ver"

    libs="${RT_GCC_CROSS_LIBSTDCXX_DIR}/src/.libs"
    rt_gcc_cross_stage_cp "$stage" "bin/libstdc++-6.dll" \
        "$libs/libstdc++-6.dll" 755 "$dest_prefix"
    [[ -f "$libs/libstdc++.a" ]] || rt_gcc_cross_die "libstdc++.a not found in $libs"
    rt_gcc_cross_stage_cp "$stage" "lib/libstdc++.a" \
        "$libs/libstdc++.a" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" \
        "lib/gcc/${RT_GCC_CROSS_TRIPLET}/${gcc_ver}/libstdc++.a" \
        "$libs/libstdc++.a" 644 "$dest_prefix"
}

function rt_gcc_cross_stage_atomic_runtime_shared {
    local stage="$1"
    local gcc_ver="${2:?gcc version required}"
    local dest_prefix="${3:?dest prefix required}"
    local libs dll= libdir=

    rt_gcc_cross_paths "$gcc_ver"
    libs="${RT_GCC_CROSS_BUILD_GCC}/${RT_GCC_CROSS_TRIPLET}/libatomic/.libs"
    [[ -d "$libs" ]] || rt_gcc_cross_die "libatomic not built (install cross-toolchain first)"
    libdir="lib/gcc/${RT_GCC_CROSS_TRIPLET}/${gcc_ver}"

    for dll in "$libs"/libatomic-*.dll; do
        [[ -f "$dll" ]] || continue
        rt_gcc_cross_install_runtime_pe_dll "$dll"
        rt_gcc_cross_stage_cp "$stage" "bin/$(basename "$dll")" \
            "$dll" 755 "$dest_prefix"
    done
    [[ -f "$libs/libatomic.dll.a" ]] \
        || rt_gcc_cross_die "libatomic.dll.a not found in $libs"
    [[ -f "$libs/libatomic.a" ]] \
        || rt_gcc_cross_die "libatomic.a not found in $libs"
    rt_gcc_cross_install_link_lib "$libs/libatomic.dll.a" "${libdir}/libatomic.dll.a"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libatomic.dll.a" \
        "$libs/libatomic.dll.a" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libatomic.a" \
        "$libs/libatomic.a" 644 "$dest_prefix"
}


function rt_gcc_cross_stage_quadmath_runtime_shared {
    local stage="$1"
    local gcc_ver="${2:?gcc version required}"
    local dest_prefix="${3:?dest prefix required}"
    local libs qm_src inc_rel libdir dll=

    rt_gcc_cross_paths "$gcc_ver"
    libs="${RT_GCC_CROSS_BUILD_GCC}/${RT_GCC_CROSS_TRIPLET}/libquadmath/.libs"
    [[ -d "$libs" ]] || rt_gcc_cross_die "libquadmath not built (install cross-toolchain first)"

    qm_src="${CB_CROSS_SRCS_DIR}/toolchain/gcc-${gcc_ver}/gcc-${gcc_ver}/libquadmath"
    libdir="lib/gcc/${RT_GCC_CROSS_TRIPLET}/${gcc_ver}"
    inc_rel="${libdir}/include"
    [[ -f "$qm_src/quadmath.h" ]] \
        || rt_gcc_cross_die "quadmath.h not found in $qm_src (install cross-toolchain first)"
    [[ -f "$libs/libquadmath.dll.a" ]] \
        || rt_gcc_cross_die "libquadmath.dll.a not found in $libs (install cross-toolchain first)"
    [[ -f "$libs/libquadmath.a" ]] \
        || rt_gcc_cross_die "libquadmath.a not found in $libs (install cross-toolchain first)"

    for dll in "$libs"/libquadmath-*.dll; do
        [[ -f "$dll" ]] || continue
        rt_gcc_cross_install_runtime_pe_dll "$dll"
        rt_gcc_cross_stage_cp "$stage" "bin/$(basename "$dll")" \
            "$dll" 755 "$dest_prefix"
    done

    rt_gcc_cross_install_link_lib "$qm_src/quadmath.h" "${inc_rel}/quadmath.h"
    rt_gcc_cross_install_link_lib "$qm_src/quadmath_weak.h" "${inc_rel}/quadmath_weak.h"
    rt_gcc_cross_install_link_lib "$libs/libquadmath.dll.a" "${libdir}/libquadmath.dll.a"
    rt_gcc_cross_stage_cp "$stage" "${inc_rel}/quadmath.h" \
        "$qm_src/quadmath.h" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${inc_rel}/quadmath_weak.h" \
        "$qm_src/quadmath_weak.h" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libquadmath.dll.a" \
        "$libs/libquadmath.dll.a" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libquadmath.a" \
        "$libs/libquadmath.a" 644 "$dest_prefix"
}


function rt_gcc_cross_ensure_libgomp_built {
    local gcc_ver="${1:?gcc version required}"
    local jobs="${2:-$CB_BUILD_JOBS}"
    local libs

    rt_gcc_cross_paths "$gcc_ver"
    rt_gcc_cross_export_path

    libs="${RT_GCC_CROSS_LIBGOMP_DIR}/.libs"
    [[ -f "$libs/libgomp-1.dll" ]] && return 0

    (cd "$RT_GCC_CROSS_BUILD_GCC" && make all-target-libgomp -j"$jobs") \
        || rt_gcc_cross_die "build libgomp failed (need --enable-libgomp in cross-c)"

    [[ -f "$libs/libgomp-1.dll" ]] \
        || rt_gcc_cross_die "libgomp-1.dll not found after build"
}

function rt_gcc_cross_stage_gomp_runtime_shared {
    local stage="$1"
    local gcc_ver="${2:?gcc version required}"
    local dest_prefix="${3:?dest prefix required}"
    local libs libdir omp_h

    rt_gcc_cross_ensure_libgomp_built "$gcc_ver"

    libs="${RT_GCC_CROSS_LIBGOMP_DIR}/.libs"
    libdir="lib/gcc/${RT_GCC_CROSS_TRIPLET}/${gcc_ver}"
    omp_h="${RT_GCC_CROSS_LIBGOMP_DIR}/omp.h"
    [[ -f "$libs/libgomp-1.dll" ]] || rt_gcc_cross_die "libgomp-1.dll missing"
    [[ -f "$libs/libgomp.dll.a" ]] || rt_gcc_cross_die "libgomp.dll.a missing"
    [[ -f "$libs/libgomp.a" ]] || rt_gcc_cross_die "libgomp.a missing"
    [[ -f "$omp_h" ]] || rt_gcc_cross_die "omp.h missing in $RT_GCC_CROSS_LIBGOMP_DIR"

    local spec="${RT_GCC_CROSS_LIBGOMP_DIR}/libgomp.spec"
    [[ -f "$spec" ]] || rt_gcc_cross_die "libgomp.spec missing in $RT_GCC_CROSS_LIBGOMP_DIR"

    rt_gcc_cross_install_runtime_pe_dll "$libs/libgomp-1.dll"
    rt_gcc_cross_install_link_lib "$libs/libgomp.dll.a" "${libdir}/libgomp.dll.a"
    rt_gcc_cross_install_link_lib "$omp_h" "${libdir}/include/omp.h"
    rt_gcc_cross_install_link_lib "$spec" "${libdir}/libgomp.spec"
    rt_gcc_cross_stage_cp "$stage" "bin/libgomp-1.dll" \
        "$libs/libgomp-1.dll" 755 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libgomp.dll.a" \
        "$libs/libgomp.dll.a" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/include/omp.h" \
        "$omp_h" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libgomp.spec" \
        "$spec" 644 "$dest_prefix"
    rt_gcc_cross_stage_cp "$stage" "${libdir}/libgomp.a" \
        "$libs/libgomp.a" 644 "$dest_prefix"
}
