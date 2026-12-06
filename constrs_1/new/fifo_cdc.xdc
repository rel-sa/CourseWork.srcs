
set req_wr_sync [get_cells -hierarchical -filter {NAME =~ */fpu_req_fifo/write_gray_sync1_reg*}]
set req_wr_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $req_wr_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 6.500 -from $req_wr_src -to $req_wr_sync
set_bus_skew 6.500 -from $req_wr_src -to $req_wr_sync

set req_rd_sync [get_cells -hierarchical -filter {NAME =~ */fpu_req_fifo/read_gray_sync1_reg*}]
set req_rd_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $req_rd_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 6.500 -from $req_rd_src -to $req_rd_sync
set_bus_skew 6.500 -from $req_rd_src -to $req_rd_sync

set resp_wr_sync [get_cells -hierarchical -filter {NAME =~ */fpu_resp_fifo/write_gray_sync1_reg*}]
set resp_wr_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $resp_wr_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 6.500 -from $resp_wr_src -to $resp_wr_sync
set_bus_skew 6.500 -from $resp_wr_src -to $resp_wr_sync

set resp_rd_sync [get_cells -hierarchical -filter {NAME =~ */fpu_resp_fifo/read_gray_sync1_reg*}]
set resp_rd_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $resp_rd_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 6.500 -from $resp_rd_src -to $resp_rd_sync
set_bus_skew 6.500 -from $resp_rd_src -to $resp_rd_sync