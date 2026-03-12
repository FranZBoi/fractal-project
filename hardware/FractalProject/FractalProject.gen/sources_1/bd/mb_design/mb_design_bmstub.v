// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2026 Advanced Micro Devices, Inc. All Rights Reserved.
// -------------------------------------------------------------------------------

`timescale 1 ps / 1 ps

(* BLOCK_STUB = "true" *)
module mb_design (
  leds_o_tri_o,
  clk_i,
  reset_i,
  H_sync_0,
  V_sync_0,
  pixels_0
);

  (* X_INTERFACE_INFO = "xilinx.com:interface:gpio:1.0 leds_o TRI_O" *)
  (* X_INTERFACE_MODE = "master leds_o" *)
  output [7:0]leds_o_tri_o;
  (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 CLK.CLK_I CLK" *)
  (* X_INTERFACE_MODE = "slave CLK.CLK_I" *)
  (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME CLK.CLK_I, FREQ_HZ 100000000, FREQ_TOLERANCE_HZ 0, PHASE 0.0, CLK_DOMAIN mb_design_clk_i, ASSOCIATED_RESET reset_i, INSERT_VIP 0" *)
  input clk_i;
  (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 RST.RESET_I RST" *)
  (* X_INTERFACE_MODE = "slave RST.RESET_I" *)
  (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME RST.RESET_I, POLARITY ACTIVE_HIGH, INSERT_VIP 0" *)
  input reset_i;
  (* X_INTERFACE_IGNORE = "true" *)
  output H_sync_0;
  (* X_INTERFACE_IGNORE = "true" *)
  output V_sync_0;
  (* X_INTERFACE_IGNORE = "true" *)
  output [11:0]pixels_0;

  // stub module has no contents

endmodule
