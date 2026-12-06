create_pblock pblock_fpu_div

add_cells_to_pblock [get_pblocks pblock_fpu_div] \
    [get_cells {system/gen_fpdiv_64_nrst.div_64_nrst}]

resize_pblock [get_pblocks pblock_fpu_div] \
    -add {SLICE_X54Y100:SLICE_X89Y139}

set_property IS_SOFT TRUE [get_pblocks pblock_fpu_div]
set_property EXCLUDE_PLACEMENT FALSE [get_pblocks pblock_fpu_div]
set_property CONTAIN_ROUTING FALSE [get_pblocks pblock_fpu_div]