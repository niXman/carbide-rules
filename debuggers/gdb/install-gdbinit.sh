#!/usr/bin/env bash
# Install relocatable etc/gdbinit and libstdc++ pretty printers into a gdb dest prefix.
# $1 dest prefix (DESTDIR + --prefix)
# $2 host prefix (first search root)
# $3 gdbinit template (contains %GCC_NAME%)
# $4 gcc version (e.g. 16.2.0) -> share/gcc-$4
# $5+ optional extra libstdcxx directories (compiler DESTDIR copies)

set -euo pipefail

dest_prefix="${1:?dest prefix}"
host_prefix="${2:?host prefix}"
template="${3:?gdbinit template}"
gcc_version="${4:?gcc version}"
gcc_name="gcc-${gcc_version}"
shift 4

[[ -f "$template" ]] || {
    echo "install-gdbinit: missing template: $template" >&2
    exit 1
}

printers_src=""
candidates=(
    "${host_prefix}/share/${gcc_name}/python/libstdcxx"
    "$@"
)
for cand in "${candidates[@]}"; do
    [[ -n "$cand" && -d "$cand" && -f "$cand/v6/printers.py" ]] || continue
    printers_src="$cand"
    break
done
if [[ -z "$printers_src" ]]; then
    echo "install-gdbinit: missing libstdc++ printers; searched:" >&2
    printf '  %s\n' "${candidates[@]}" >&2
    exit 1
fi

mkdir -p "${dest_prefix}/etc" \
    "${dest_prefix}/share/${gcc_name}/python"
sed "s|%GCC_NAME%|${gcc_name}|g" "$template" > "${dest_prefix}/etc/gdbinit"
if grep -q '%GCC_NAME%' "${dest_prefix}/etc/gdbinit"; then
    echo "install-gdbinit: %GCC_NAME% still present in ${dest_prefix}/etc/gdbinit" >&2
    exit 1
fi
cp -a "$printers_src" "${dest_prefix}/share/${gcc_name}/python/"
