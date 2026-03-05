// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2026 Advanced Micro Devices, Inc. All Rights Reserved.
// -------------------------------------------------------------------------------

`timescale 1 ps / 1 ps

(* BLOCK_STUB = "true" *)
module mb_design (
  leds_o_tri_o,
  clk_i,
  reset_i,
  UART_0_rxd,
  UART_0_txd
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
  (* X_INTERFACE_INFO = "xilinx.com:interface:uart:1.0 UART_0 RxD" *)
  (* X_INTERFACE_MODE = "master UART_0" *)
  input UART_0_rxd;
  (* X_INTERFACE_INFO = "xilinx.com:interface:uart:1.0 UART_0 TxD" *)
  output UART_0_txd;

  // stub module has no contents

endmodule
