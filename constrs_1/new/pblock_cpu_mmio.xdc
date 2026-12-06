create_pblock pblock_cpu_mmio

add_cells_to_pblock [get_pblocks pblock_cpu_mmio] [get_cells {system/cpu system/mmio}]

resize_pblock [get_pblocks pblock_cpu_mmio] -add {SLICE_X56Y70:SLICE_X89Y109}
resize_pblock [get_pblocks pblock_cpu_mmio] -add {RAMB36_X2Y14:RAMB36_X2Y21}
resize_pblock [get_pblocks pblock_cpu_mmio] -add {RAMB18_X2Y28:RAMB18_X2Y43}

set_property IS_SOFT           TRUE  [get_pblocks pblock_cpu_mmio]
set_property EXCLUDE_PLACEMENT FALSE [get_pblocks pblock_cpu_mmio]
set_property CONTAIN_ROUTING   FALSE [get_pblocks pblock_cpu_mmio]