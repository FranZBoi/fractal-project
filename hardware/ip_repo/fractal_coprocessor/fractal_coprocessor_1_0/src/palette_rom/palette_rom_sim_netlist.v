// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2024.2 (win64) Build 5239630 Fri Nov 08 22:35:27 MST 2024
// Date        : Sun May  3 16:58:28 2026
// Host        : D28fn400 running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode funcsim
//               c:/Workspace-Hepia-2026/fractal-project/hardware/ip_repo/fractal_coprocessor/fractal_coprocessor_1_0/src/palette_rom/palette_rom_sim_netlist.v
// Design      : palette_rom
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xc7a200tsbg484-1
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "palette_rom,blk_mem_gen_v8_4_9,{}" *) (* downgradeipidentifiedwarnings = "yes" *) (* x_core_info = "blk_mem_gen_v8_4_9,Vivado 2024.2" *) 
(* NotValidForBitStream *)
module palette_rom
   (clka,
    wea,
    addra,
    dina,
    douta);
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA CLK" *) (* x_interface_mode = "slave BRAM_PORTA" *) (* x_interface_parameter = "XIL_INTERFACENAME BRAM_PORTA, MEM_ADDRESS_MODE BYTE_ADDRESS, MEM_SIZE 8192, MEM_WIDTH 32, MEM_ECC NONE, MASTER_TYPE OTHER, READ_LATENCY 1" *) input clka;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA WE" *) input [0:0]wea;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA ADDR" *) input [13:0]addra;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA DIN" *) input [11:0]dina;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA DOUT" *) output [11:0]douta;

  wire [13:0]addra;
  wire clka;
  wire [11:0]dina;
  wire [11:0]douta;
  wire [0:0]wea;
  wire NLW_U0_dbiterr_UNCONNECTED;
  wire NLW_U0_rsta_busy_UNCONNECTED;
  wire NLW_U0_rstb_busy_UNCONNECTED;
  wire NLW_U0_s_axi_arready_UNCONNECTED;
  wire NLW_U0_s_axi_awready_UNCONNECTED;
  wire NLW_U0_s_axi_bvalid_UNCONNECTED;
  wire NLW_U0_s_axi_dbiterr_UNCONNECTED;
  wire NLW_U0_s_axi_rlast_UNCONNECTED;
  wire NLW_U0_s_axi_rvalid_UNCONNECTED;
  wire NLW_U0_s_axi_sbiterr_UNCONNECTED;
  wire NLW_U0_s_axi_wready_UNCONNECTED;
  wire NLW_U0_sbiterr_UNCONNECTED;
  wire [11:0]NLW_U0_doutb_UNCONNECTED;
  wire [13:0]NLW_U0_rdaddrecc_UNCONNECTED;
  wire [3:0]NLW_U0_s_axi_bid_UNCONNECTED;
  wire [1:0]NLW_U0_s_axi_bresp_UNCONNECTED;
  wire [13:0]NLW_U0_s_axi_rdaddrecc_UNCONNECTED;
  wire [11:0]NLW_U0_s_axi_rdata_UNCONNECTED;
  wire [3:0]NLW_U0_s_axi_rid_UNCONNECTED;
  wire [1:0]NLW_U0_s_axi_rresp_UNCONNECTED;

  (* C_ADDRA_WIDTH = "14" *) 
  (* C_ADDRB_WIDTH = "14" *) 
  (* C_ALGORITHM = "1" *) 
  (* C_AXI_ID_WIDTH = "4" *) 
  (* C_AXI_SLAVE_TYPE = "0" *) 
  (* C_AXI_TYPE = "1" *) 
  (* C_BYTE_SIZE = "9" *) 
  (* C_COMMON_CLK = "0" *) 
  (* C_COUNT_18K_BRAM = "2" *) 
  (* C_COUNT_36K_BRAM = "3" *) 
  (* C_CTRL_ECC_ALGO = "NONE" *) 
  (* C_DEFAULT_DATA = "0" *) 
  (* C_DISABLE_WARN_BHV_COLL = "0" *) 
  (* C_DISABLE_WARN_BHV_RANGE = "0" *) 
  (* C_ELABORATION_DIR = "./" *) 
  (* C_ENABLE_32BIT_ADDRESS = "0" *) 
  (* C_EN_DEEPSLEEP_PIN = "0" *) 
  (* C_EN_ECC_PIPE = "0" *) 
  (* C_EN_RDADDRA_CHG = "0" *) 
  (* C_EN_RDADDRB_CHG = "0" *) 
  (* C_EN_SAFETY_CKT = "0" *) 
  (* C_EN_SHUTDOWN_PIN = "0" *) 
  (* C_EN_SLEEP_PIN = "0" *) 
  (* C_EST_POWER_SUMMARY = "Estimated Power for IP     :     6.011397 mW" *) 
  (* C_FAMILY = "artix7" *) 
  (* C_HAS_AXI_ID = "0" *) 
  (* C_HAS_ENA = "0" *) 
  (* C_HAS_ENB = "0" *) 
  (* C_HAS_INJECTERR = "0" *) 
  (* C_HAS_MEM_OUTPUT_REGS_A = "1" *) 
  (* C_HAS_MEM_OUTPUT_REGS_B = "0" *) 
  (* C_HAS_MUX_OUTPUT_REGS_A = "0" *) 
  (* C_HAS_MUX_OUTPUT_REGS_B = "0" *) 
  (* C_HAS_REGCEA = "0" *) 
  (* C_HAS_REGCEB = "0" *) 
  (* C_HAS_RSTA = "0" *) 
  (* C_HAS_RSTB = "0" *) 
  (* C_HAS_SOFTECC_INPUT_REGS_A = "0" *) 
  (* C_HAS_SOFTECC_OUTPUT_REGS_B = "0" *) 
  (* C_INITA_VAL = "0" *) 
  (* C_INITB_VAL = "0" *) 
  (* C_INIT_FILE = "palette_rom.mem" *) 
  (* C_INIT_FILE_NAME = "palette_rom.mif" *) 
  (* C_INTERFACE_TYPE = "0" *) 
  (* C_LOAD_INIT_FILE = "1" *) 
  (* C_MEM_TYPE = "0" *) 
  (* C_MUX_PIPELINE_STAGES = "0" *) 
  (* C_PRIM_TYPE = "1" *) 
  (* C_READ_DEPTH_A = "10001" *) 
  (* C_READ_DEPTH_B = "10001" *) 
  (* C_READ_LATENCY_A = "1" *) 
  (* C_READ_LATENCY_B = "1" *) 
  (* C_READ_WIDTH_A = "12" *) 
  (* C_READ_WIDTH_B = "12" *) 
  (* C_RSTRAM_A = "0" *) 
  (* C_RSTRAM_B = "0" *) 
  (* C_RST_PRIORITY_A = "CE" *) 
  (* C_RST_PRIORITY_B = "CE" *) 
  (* C_SIM_COLLISION_CHECK = "ALL" *) 
  (* C_USE_BRAM_BLOCK = "0" *) 
  (* C_USE_BYTE_WEA = "0" *) 
  (* C_USE_BYTE_WEB = "0" *) 
  (* C_USE_DEFAULT_DATA = "0" *) 
  (* C_USE_ECC = "0" *) 
  (* C_USE_SOFTECC = "0" *) 
  (* C_USE_URAM = "0" *) 
  (* C_WEA_WIDTH = "1" *) 
  (* C_WEB_WIDTH = "1" *) 
  (* C_WRITE_DEPTH_A = "10001" *) 
  (* C_WRITE_DEPTH_B = "10001" *) 
  (* C_WRITE_MODE_A = "WRITE_FIRST" *) 
  (* C_WRITE_MODE_B = "WRITE_FIRST" *) 
  (* C_WRITE_WIDTH_A = "12" *) 
  (* C_WRITE_WIDTH_B = "12" *) 
  (* C_XDEVICEFAMILY = "artix7" *) 
  (* downgradeipidentifiedwarnings = "yes" *) 
  (* is_du_within_envelope = "true" *) 
  palette_rom_blk_mem_gen_v8_4_9 U0
       (.addra(addra),
        .addrb({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .clka(clka),
        .clkb(1'b0),
        .dbiterr(NLW_U0_dbiterr_UNCONNECTED),
        .deepsleep(1'b0),
        .dina(dina),
        .dinb({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .douta(douta),
        .doutb(NLW_U0_doutb_UNCONNECTED[11:0]),
        .eccpipece(1'b0),
        .ena(1'b0),
        .enb(1'b0),
        .injectdbiterr(1'b0),
        .injectsbiterr(1'b0),
        .rdaddrecc(NLW_U0_rdaddrecc_UNCONNECTED[13:0]),
        .regcea(1'b1),
        .regceb(1'b1),
        .rsta(1'b0),
        .rsta_busy(NLW_U0_rsta_busy_UNCONNECTED),
        .rstb(1'b0),
        .rstb_busy(NLW_U0_rstb_busy_UNCONNECTED),
        .s_aclk(1'b0),
        .s_aresetn(1'b0),
        .s_axi_araddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arburst({1'b0,1'b0}),
        .s_axi_arid({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arlen({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arready(NLW_U0_s_axi_arready_UNCONNECTED),
        .s_axi_arsize({1'b0,1'b0,1'b0}),
        .s_axi_arvalid(1'b0),
        .s_axi_awaddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awburst({1'b0,1'b0}),
        .s_axi_awid({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awlen({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awready(NLW_U0_s_axi_awready_UNCONNECTED),
        .s_axi_awsize({1'b0,1'b0,1'b0}),
        .s_axi_awvalid(1'b0),
        .s_axi_bid(NLW_U0_s_axi_bid_UNCONNECTED[3:0]),
        .s_axi_bready(1'b0),
        .s_axi_bresp(NLW_U0_s_axi_bresp_UNCONNECTED[1:0]),
        .s_axi_bvalid(NLW_U0_s_axi_bvalid_UNCONNECTED),
        .s_axi_dbiterr(NLW_U0_s_axi_dbiterr_UNCONNECTED),
        .s_axi_injectdbiterr(1'b0),
        .s_axi_injectsbiterr(1'b0),
        .s_axi_rdaddrecc(NLW_U0_s_axi_rdaddrecc_UNCONNECTED[13:0]),
        .s_axi_rdata(NLW_U0_s_axi_rdata_UNCONNECTED[11:0]),
        .s_axi_rid(NLW_U0_s_axi_rid_UNCONNECTED[3:0]),
        .s_axi_rlast(NLW_U0_s_axi_rlast_UNCONNECTED),
        .s_axi_rready(1'b0),
        .s_axi_rresp(NLW_U0_s_axi_rresp_UNCONNECTED[1:0]),
        .s_axi_rvalid(NLW_U0_s_axi_rvalid_UNCONNECTED),
        .s_axi_sbiterr(NLW_U0_s_axi_sbiterr_UNCONNECTED),
        .s_axi_wdata({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_wlast(1'b0),
        .s_axi_wready(NLW_U0_s_axi_wready_UNCONNECTED),
        .s_axi_wstrb(1'b0),
        .s_axi_wvalid(1'b0),
        .sbiterr(NLW_U0_sbiterr_UNCONNECTED),
        .shutdown(1'b0),
        .sleep(1'b0),
        .wea(wea),
        .web(1'b0));
endmodule
`pragma protect begin_protected
`pragma protect version = 1
`pragma protect encrypt_agent = "XILINX"
`pragma protect encrypt_agent_info = "Xilinx Encryption Tool 2024.2"
`pragma protect key_keyowner="Synopsys", key_keyname="SNPS-VCS-RSA-2", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=128)
`pragma protect key_block
FPXllyX2NFs/RMngGqZy2bLYbZr92CdofeZrJOHklWXExpaPgHNYp2Lzm4MnflbnrfSkCmLwwKT5
zfRgEip7FKQ5Zhb73p0MAIADixBZ/ZRt4hQkJL0T9brm0waLHfanjnov2aCX6jN3LbQc3ujmDga6
Dd73k78u4xjRTDv1/P4=

`pragma protect key_keyowner="Aldec", key_keyname="ALDEC15_001", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
kr7VKKvChFoiyRCReag+OvU3jnmG9pN0cv+BxhNmMKLthg/ksgNZyU3L+fQ7cmIQELtlUjwjkBAP
Jjq5RsCnHbJxj+Ys1GNhriiBsxLqxWCP8onhAVvgZN2xZFOih0UWpqlU8NVP8Eww1ohvkDgxTstC
3kDmYehxIUJjqCC/mgRZmuezqugrFdubYmBoz16tUvD17iA5qqCIMS9xSIXYp2LBNekmWEwrVqzu
R4koEo4UlXl/CEw0XY3QvMoHnlXgu6N/6sc+nxZtKSwjiMVvGnZE9UVvJPAC3Hn3zKFGlK53mmGO
Tj0dWzhwX0ahSYzkyJC/HLdbGZmriL2UNvDyFw==

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-VELOCE-RSA", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=128)
`pragma protect key_block
CaLc9FGt3AdRHfNtGAsGFY/QEvHY1Vv4TvvgCDsdDMqiuDeLizFJDJeskBWjeKDoE2cufK8TxiBq
mySRQNJoeOKnxTiDdf+Rx6m0iR6h/YeswegYwgghpM5KVrl6mSwF3+4yEovPM7a+9ArDQ5vl+WT8
SilNGzyW0KnTwe7+szs=

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-VERIF-SIM-RSA-2", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
cEnudSW1X71p0Xuq6jrXOxHnBku87IA0RA3zKqmeZHZM0r+9rEm5MSzX8RecnQ994yiqeyxbIH2l
fGEzUzr0ZzryS3fkf2LnJuB39f2YARW9eVCSiaeWaraZuY1l89T+h3vgdlurS/1LIraYLS1MyOXa
6F1LAcQp3W4OO4ctc3q1FRMZGldRS1biMsKwJ8Lxj8NEOm67UfgFrJNQAxbVXEfbWRWhKtwNxcTB
JbgC8j4EHkIA46mzoHloeBAL6KieplQUBjKXSSTb66rxglbFhWLy+mirROHcocu9J4ZbvTRYZEww
4lso1lqAllVLAoKYqa3WImZuSRoTbGDngBt9Lg==

`pragma protect key_keyowner="Real Intent", key_keyname="RI-RSA-KEY-1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
rOyI+x4PlmKcVSFoN3oKgSYpVlmYxc194Ej04il/YmBg10xopy4zmtu5sdCP/uGSNYcNGWeAiw01
mNf98KyNgTUFXruHCA38qjhhEIvl4vfWWn3W3mFRxrIuwmnreT6qTvgMaxIkCdVBDP7Iy7O6WmCf
3Va5X5hnCHhtXgX5UYniBHiLjmupv63B8XMAYDH2n6mQ3H0DF7mtb7psBafd0Z6+IWUbmzwMtKrf
ZrRJBGAhNT0i1KrEjEh/rWjN7Z7N32zQ+Pl1kc5gYCQIX5McfdTdqSaRVXZ/HF90ymS7/8d5LDyj
Er+ORdcjnOn6oAyY4PuUUl4OYUHv5k+RglTe5Q==

`pragma protect key_keyowner="Xilinx", key_keyname="xilinxt_2023_11", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
bJa7kPSpDipzoJoQu1APEjc8vFLqBfQZK/grZvWijD7/FgMTerFCWLUY6n8DWeGdvjXvTeyrqCHE
2rP/H57wUqPC8tIJlGm6ZYQGjZ3TgYqLrJshDE5zYMTO//q0vuSraWvZP7A7SLuW6y7tFE/nplpx
L8gbYORx6j70okGUwnamCMS9yhFr7Z2QTJne1k4GNFGvy66URk3k5cBPl5j4/1yc4xGV+aWYl6L8
q8RorRU/CltObHKrji/jdiY1WtdGrkpRyCEFc+XNPazL9xSLLu5bz6XlvKwoks+8a5KYT/VFUovM
JbM0bpAXM8Z7rGaPuXjqXtZBg5praTZLu/WNcA==

`pragma protect key_keyowner="Metrics Technologies Inc.", key_keyname="DSim", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
PYKBDinOGc/kIVdFzXrz2wA4/QNFxLDrQfTWfR5TjYE6bm49vrZi0bawcr9HXp4OP1+XxPLB3oCP
oV5e/rYeDln531ebt8yEg27XCoSHEX4FU8oG8aBJ8fqgWayOnAMJt025WodOxuZXbhT1zPo7J3uh
6iO9Mv7RtYE2fZ1W+G8oN//FTOEJYPWlKYnt0cDeZrN3I4rHHptZHuu7l8T+df0PYea3x6U3Mvkl
ojZ+TwQtdu0NuYY5j3QNgx3+W2XYq1M773FAnEz/deW54EjE+jf1jjrBk2pl8SYxeKuutS15oPVF
eHdqXYVcJxoUY5JH8z04lITKEnZ4oq6sYS6dog==

`pragma protect key_keyowner="Atrenta", key_keyname="ATR-SG-RSA-1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=384)
`pragma protect key_block
tl+2vFCWZ583gQGsVC7oopz2NCKBiJ9uOHYBGzJZheOHJMqI/ehNvo25l710eBx00tztXzM30AH6
ZhAJg+kJwE2jO0MV5fmG5dnwXmLqoGEJMBs7xwWxvYK7w/0z9M0AJKD7HnuC+IiLhNU/fIxyuE+I
+vWqp//RcfY0tMMp2I2J1yEW6GUahS1ve/4JchssZ7Xu7VthoSDWXMQWATbvsUsDzeSo2+Ruz8Kq
Dc05HqEU8NgBxDPPEKLCcdKLp4byglwj7iCAtCjsPy8P18qjgb2sycFjNgmaiNMMB51WqeD+hneG
hLOue9bqVdEojkrb3q4WbsGZKz0bAGsryxslOlYHP1b8vey3yI2ixA80wyERe8d3GRIeZiSxGykH
qWxsE6x/iyi8QRb5mXZPMApA+Fln8tYmn7+1rFCm8gF4gJWhr1PsSJqTi658symGrzT0Ghjvf2QL
SvvoaeNdy0pOsWs7jLBFndd4GiFA+9K6Y33sziLToU9EvvFokENIslod

`pragma protect key_keyowner="Cadence Design Systems.", key_keyname="CDS_RSA_KEY_VER_1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
oYiCujFRj1F3wKsGZlHR9niEtR9MLXEVAVfy+f/3xrmpW6Ye5a+fBCvm4TH+iRQefGHNdMPnzTNW
K/pEPAS9uMJjOdFiu+APT+LYrSRnEg4W0dX5buSDGM6LBWAuMseoTMjbJJoYDGLRckJgW43E30mX
ej4823nkbfwc+Ecbrup825qLyv8RTQLNHafvJA5lSapdqXwnlOIYRmcHn+sfAh5pGv9kW9aokcdh
ObR2XYxX99rYloyvz3x0pmjxD5ILW4SQMB1IUEuuyqX6eb5IQ+kZ41hjvsHIuQH29vzpCfV9Jqha
WC5yxxK1R+cleZSKD1H1gVzbTei8uFs/91Bgeg==

`pragma protect key_keyowner="Synplicity", key_keyname="SYNP15_1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
urNc+S8AFPj+GVFdqJE5V7P8O6QI6MA3nkwYb8NKbYbVufnXKg6voJIRYYeYr7EOa8mrqirozWbY
Lln9SLWnkaAy2LvL/N6WahoQdCt++4RH+xe768XvSrVUFPrIwZRixqMLurc/tPov4i5P/ukZKl18
ZPZvXRzUNlvCZnMPcF+5QCQihqPbjcZ0YyGgWgX/ipTGG3sNqmylGN7qLa4Rgqu/mB5a2xVyu5Wc
911+/X3VVFx697WVaP5V0SbOzYN8R8+8B8kdznwixMA+f4lSbBXyRysVOSzYjo8bKEMqyKMVBQn9
xDmEuV0DvVWXdO7VPvWA1LuJFwS07OxeI2GCcQ==

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-PREC-RSA", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
QcP7fsLZxaDrG29e9HQeXfu2TsKsdyW7Yc1vWct6lbmDEfXkWMU1fFWSPIjPzRc9UOnfEu0bRn+B
D+8MWokqes3WF7txljBmgUPiNGZ8arUU6ENa/IY/Wv7iaB/ZKM5PtdnFAkjDIrYyKFCTz/U6Yzwi
hBGGarK/wYQOLzeeKRewiPTiNUL7tztWuMZ1t1msxD951EeKrwjrjcXIIuf/TzrOGUOlWgjHlnrl
4Q/lfMAnRLBNTSWG+5wWewCE8jK2X/gJ5AV4p3x1WP3+JglbxpP39l3pzedXqciZPbuz2XlFnRPV
KByaUaAShzJ56p8+0HjWebibqQdieGNPiPWW0Q==

`pragma protect data_method = "AES128-CBC"
`pragma protect encoding = (enctype = "BASE64", line_length = 76, bytes = 87200)
`pragma protect data_block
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
`pragma protect end_protected
`ifndef GLBL
`define GLBL
`timescale  1 ps / 1 ps

module glbl ();

    parameter ROC_WIDTH = 100000;
    parameter TOC_WIDTH = 0;
    parameter GRES_WIDTH = 10000;
    parameter GRES_START = 10000;

//--------   STARTUP Globals --------------
    wire GSR;
    wire GTS;
    wire GWE;
    wire PRLD;
    wire GRESTORE;
    tri1 p_up_tmp;
    tri (weak1, strong0) PLL_LOCKG = p_up_tmp;

    wire PROGB_GLBL;
    wire CCLKO_GLBL;
    wire FCSBO_GLBL;
    wire [3:0] DO_GLBL;
    wire [3:0] DI_GLBL;
   
    reg GSR_int;
    reg GTS_int;
    reg PRLD_int;
    reg GRESTORE_int;

//--------   JTAG Globals --------------
    wire JTAG_TDO_GLBL;
    wire JTAG_TCK_GLBL;
    wire JTAG_TDI_GLBL;
    wire JTAG_TMS_GLBL;
    wire JTAG_TRST_GLBL;

    reg JTAG_CAPTURE_GLBL;
    reg JTAG_RESET_GLBL;
    reg JTAG_SHIFT_GLBL;
    reg JTAG_UPDATE_GLBL;
    reg JTAG_RUNTEST_GLBL;

    reg JTAG_SEL1_GLBL = 0;
    reg JTAG_SEL2_GLBL = 0 ;
    reg JTAG_SEL3_GLBL = 0;
    reg JTAG_SEL4_GLBL = 0;

    reg JTAG_USER_TDO1_GLBL = 1'bz;
    reg JTAG_USER_TDO2_GLBL = 1'bz;
    reg JTAG_USER_TDO3_GLBL = 1'bz;
    reg JTAG_USER_TDO4_GLBL = 1'bz;

    assign (strong1, weak0) GSR = GSR_int;
    assign (strong1, weak0) GTS = GTS_int;
    assign (weak1, weak0) PRLD = PRLD_int;
    assign (strong1, weak0) GRESTORE = GRESTORE_int;

    initial begin
	GSR_int = 1'b1;
	PRLD_int = 1'b1;
	#(ROC_WIDTH)
	GSR_int = 1'b0;
	PRLD_int = 1'b0;
    end

    initial begin
	GTS_int = 1'b1;
	#(TOC_WIDTH)
	GTS_int = 1'b0;
    end

    initial begin 
	GRESTORE_int = 1'b0;
	#(GRES_START);
	GRESTORE_int = 1'b1;
	#(GRES_WIDTH);
	GRESTORE_int = 1'b0;
    end

endmodule
`endif
