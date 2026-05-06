----------------------------------------------------------------------------------
--                                 _             _
--                                | |_  ___ _ __(_)__ _
--                                | ' \/ -_) '_ \ / _` |
--                                |_||_\___| .__/_\__,_|
--                                         |_|
--
----------------------------------------------------------------------------------
--
-- Company: HEPIA // HES-SO
-- Authors: Tom Andrivet <tom.andrivet@hes-so.ch>
--          Francesco Corvaglia <francesc.corvagli@hes-so.ch>
--
-- Module Name: fractal_coprocessor - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: high level of the fractal coprocessor
--
-- Last update: 2026-05-03
--
---------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fractal_coprocessor is
	generic (
		-- Users to add parameters here
		AXI_INTERN_ADDR_WIDTH: integer := 5;
        CALC_Q_FRAC: integer := 29;
        CALC_INTERNAL_Q_FRAC: integer := 40;
		-- User parameters ends
		-- Do not modify the parameters beyond this line


		-- Parameters of Axi Slave Bus Interface S00_AXI
		C_S00_AXI_DATA_WIDTH	: integer	:= 32;
		C_S00_AXI_ADDR_WIDTH	: integer	:= 32
	);
	port (
		-- Users to add ports here
        irq: out std_logic;
		-- User ports ends
		-- Do not modify the ports beyond this line


		-- Ports of Axi Slave Bus Interface S00_AXI
		s00_axi_aclk	: in std_logic;
		s00_axi_aresetn	: in std_logic;
		s00_axi_awaddr	: in std_logic_vector(C_S00_AXI_ADDR_WIDTH-1 downto 0);
		s00_axi_awprot	: in std_logic_vector(2 downto 0);
		s00_axi_awvalid	: in std_logic;
		s00_axi_awready	: out std_logic;
		s00_axi_wdata	: in std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
		s00_axi_wstrb	: in std_logic_vector((C_S00_AXI_DATA_WIDTH/8)-1 downto 0);
		s00_axi_wvalid	: in std_logic;
		s00_axi_wready	: out std_logic;
		s00_axi_bresp	: out std_logic_vector(1 downto 0);
		s00_axi_bvalid	: out std_logic;
		s00_axi_bready	: in std_logic;
		s00_axi_araddr	: in std_logic_vector(C_S00_AXI_ADDR_WIDTH-1 downto 0);
		s00_axi_arprot	: in std_logic_vector(2 downto 0);
		s00_axi_arvalid	: in std_logic;
		s00_axi_arready	: out std_logic;
		s00_axi_rdata	: out std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
		s00_axi_rresp	: out std_logic_vector(1 downto 0);
		s00_axi_rvalid	: out std_logic;
		s00_axi_rready	: in std_logic
	);
end fractal_coprocessor;

architecture arch_imp of fractal_coprocessor is
    component axi4lite_if is
        generic (
            C_DATA_WIDTH : integer := 32;
            C_ADDR_WIDTH : integer := 5
        );
        port (
            s_axi_aclk    : in  std_logic;
            s_axi_aresetn : in  std_logic;
            -- AXI4-Lite Write interface
            s_axi_awaddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH-1 downto 0);
            s_axi_awvalid : in  std_logic;
            s_axi_awready : out std_logic;
            s_axi_wdata   : in  std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
            s_axi_wstrb   : in  std_logic_vector(3 downto 0);
            s_axi_wvalid  : in  std_logic;
            s_axi_wready  : out std_logic;
            s_axi_bresp   : out std_logic_vector(1 downto 0);
            s_axi_bvalid  : out std_logic;
            s_axi_bready  : in  std_logic;
            -- AXI4-Lite Read interface
            s_axi_araddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH-1 downto 0);
            s_axi_arvalid : in  std_logic;
            s_axi_arready : out std_logic;
            s_axi_rdata   : out std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
            s_axi_rresp   : out std_logic_vector(1 downto 0);
            s_axi_rvalid  : out std_logic;
            s_axi_rready  : in  std_logic;
            -- Write register interface
            wr_valid_o    : out std_logic;
            wr_addr_o     : out std_logic_vector((AXI_INTERN_ADDR_WIDTH - 1) downto 0);
            wr_data_o     : out std_logic_vector((C_S00_AXI_DATA_WIDTH - 1) downto 0);
            -- Read register interface
            rd_valid_o    : out std_logic;
            rd_addr_o     : out std_logic_vector((AXI_INTERN_ADDR_WIDTH - 1) downto 0);
            rd_data_i     : in  std_logic_vector((C_S00_AXI_DATA_WIDTH - 1) downto 0)
    );
    end component axi4lite_if;
    
    component fractal_regs is
        generic (
            C_DATA_WIDTH : integer := 32;
            C_ADDR_WIDTH : integer := 5;
            CALC_Q_FRAC: integer := 29;
            CALC_INTERNAL_Q_FRAC: integer := 40
        );
        port (
            clk_i: in std_logic;
            resetn: in std_logic;
            
            wr_valid_i: in std_logic;
            wr_addr_i: in std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
            wr_data_i: in std_logic_vector((C_DATA_WIDTH - 1) downto 0);
            
            rd_valid_i: in std_logic;
            rd_addr_i: in std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
            rd_data_o: out std_logic_vector((C_DATA_WIDTH - 1) downto 0);
            
            irq_o: out std_logic
        );
    end component;

    signal wr_valid : std_logic;
    signal wr_addr : std_logic_vector((AXI_INTERN_ADDR_WIDTH - 1) downto 0);
    signal wr_data : std_logic_vector((C_S00_AXI_DATA_WIDTH - 1) downto 0);
    signal rd_valid : std_logic;
    signal rd_addr : std_logic_vector((AXI_INTERN_ADDR_WIDTH - 1) downto 0);
    signal rd_data : std_logic_vector((C_S00_AXI_DATA_WIDTH - 1) downto 0);
begin
    axi4lite_if_i : axi4lite_if
        generic map (
            C_DATA_WIDTH => C_S00_AXI_DATA_WIDTH,
            C_ADDR_WIDTH => AXI_INTERN_ADDR_WIDTH
        )
        port map (
            s_axi_aclk    => s00_axi_aclk,
            s_axi_aresetn => s00_axi_aresetn,
            s_axi_awaddr  => s00_axi_awaddr,
            s_axi_awvalid => s00_axi_awvalid,
            s_axi_awready => s00_axi_awready,
            s_axi_wdata   => s00_axi_wdata,
            s_axi_wstrb   => s00_axi_wstrb,
            s_axi_wvalid  => s00_axi_wvalid,
            s_axi_wready  => s00_axi_wready,
            s_axi_bresp   => s00_axi_bresp,
            s_axi_bvalid  => s00_axi_bvalid,
            s_axi_bready  => s00_axi_bready,
            s_axi_araddr  => s00_axi_araddr,
            s_axi_arvalid => s00_axi_arvalid,
            s_axi_arready => s00_axi_arready,
            s_axi_rdata   => s00_axi_rdata,
            s_axi_rresp   => s00_axi_rresp,
            s_axi_rvalid  => s00_axi_rvalid,
            s_axi_rready  => s00_axi_rready,
            wr_valid_o    => wr_valid,
            wr_addr_o     => wr_addr,
            wr_data_o     => wr_data,
            rd_valid_o    => rd_valid,
            rd_addr_o     => rd_addr,
            rd_data_i     => rd_data
        );

    fractal_regs_i: fractal_regs
        generic map(
            C_DATA_WIDTH => C_S00_AXI_DATA_WIDTH,
            C_ADDR_WIDTH => AXI_INTERN_ADDR_WIDTH,
            CALC_Q_FRAC => CALC_Q_FRAC,
            CALC_INTERNAL_Q_FRAC => CALC_INTERNAL_Q_FRAC
        )
        port map(
            clk_i => s00_axi_aclk,
            resetn => s00_axi_aresetn,
            
            wr_valid_i => wr_valid,
            wr_addr_i => wr_addr,
            wr_data_i => wr_data,
            
            rd_valid_i => rd_valid,
            rd_addr_i => rd_addr,
            rd_data_o => rd_data,
            irq_o => irq
        );

end arch_imp;

