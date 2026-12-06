# CDC constraints for fpu_req_fifo and fpu_resp_fifo.
# 7.000 ns is below the 140 MHz clock period (7.143 ns).
# Use this file for implementation only.

# Request FIFO: write pointer, 125 MHz -> 140 MHz.
set req_wr_sync [get_cells -hierarchical -filter {NAME =~ */fpu_req_fifo/write_gray_sync1_reg*}]
set req_wr_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $req_wr_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 7.000 -from $req_wr_src -to $req_wr_sync
set_bus_skew 7.000 -from $req_wr_src -to $req_wr_sync

# Request FIFO: read pointer, 140 MHz -> 125 MHz.
set req_rd_sync [get_cells -hierarchical -filter {NAME =~ */fpu_req_fifo/read_gray_sync1_reg*}]
set req_rd_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $req_rd_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 7.000 -from $req_rd_src -to $req_rd_sync
set_bus_skew 7.000 -from $req_rd_src -to $req_rd_sync

# Response FIFO: write pointer, 140 MHz -> 125 MHz.
set resp_wr_sync [get_cells -hierarchical -filter {NAME =~ */fpu_resp_fifo/write_gray_sync1_reg*}]
set resp_wr_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $resp_wr_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 7.000 -from $resp_wr_src -to $resp_wr_sync
set_bus_skew 7.000 -from $resp_wr_src -to $resp_wr_sync

# Response FIFO: read pointer, 125 MHz -> 140 MHz.
set resp_rd_sync [get_cells -hierarchical -filter {NAME =~ */fpu_resp_fifo/read_gray_sync1_reg*}]
set resp_rd_src [all_fanin -flat -startpoints_only -only_cells \
    -to [get_pins -of_objects $resp_rd_sync -filter {REF_PIN_NAME == D}]]
set_max_delay -datapath_only 7.000 -from $resp_rd_src -to $resp_rd_sync
set_bus_skew 7.000 -from $resp_rd_src -to $resp_rd_sync