#!/usr/bin/env bash

[[ -n "${PE_IMAGE_BASE_SH:+x}" ]] && return 0
PE_IMAGE_BASE_SH=1

PE_CLUSTER_NOASLR='-Wl,--disable-high-entropy-va -Wl,--disable-dynamicbase'
PE_IMAGE_LIBGCC=0x141000000
PE_IMAGE_LIBSTDCXX=0x142000000
PE_IMAGE_MCFGTHREAD=0x143000000

function pe_ldflags_imagebase {
    local base="$1"

    echo "$PE_CLUSTER_NOASLR -Wl,--image-base,$base"
}
