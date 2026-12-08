`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 11:39:39
// Design Name: 
// Module Name: uart_tx
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module uart_tx #(parameter CLK_FREQ =27,
                 parameter BAUD_RATE=115200)(
        input clk,
        input rst_n,
        input [7:0]  tx_data,
        input tx_data_valid,
        output reg tx_data_ready,
        output tx_pin
);

localparam CYCLE=(CLK_FREQ * 1000000)/BAUD_RATE;
localparam IDLE=2'b00,  
           START=2'b01,
           SEND_BYTE=2'b10,
           STOP=2'b11;
 localparam     CNT_W=$clog2(CYCLE);
 reg [1:0] state,next_state;
 reg [CNT_W -1 : 0] cycle_count;
 reg[2:0] bit_count;
 reg [7:0] tx_data_latch;
 reg tx_reg;
 assign tx_pin = tx_reg;
 
 //Next state Combinational logic
 always @(*) begin
 case(state)
 IDLE: 
        if(tx_data_valid && tx_data_ready) next_state= START;
        else next_state=IDLE;
START:  if(cycle_count==CYCLE-1)
                next_state= SEND_BYTE;
        else next_state=START;
SEND_BYTE: if(cycle_count==CYCLE-1 && bit_count==3'd7)
                next_state=STOP;
           else next_state=SEND_BYTE;
STOP: if(cycle_count==CYCLE-1) 
                next_state=IDLE;
        else next_state=STOP;
default: next_state=IDLE;
endcase
end

//State Register
 always @(posedge clk or negedge rst_n) begin
if(~rst_n)
    state<=IDLE;
else state<=next_state;
end 

//Valid /Ready handshake control
always @(posedge clk or negedge rst_n) begin
if(~rst_n) tx_data_ready<=1'b0;
else if(state==IDLE) 
            if(tx_data_valid && tx_data_ready) tx_data_ready<=1'b0;
            else tx_data_ready<=1'b1;
else if(state==STOP && cycle_count==CYCLE-1) tx_data_ready<=1'b1;
end

//Latch byte only on valid handshake 
 always @(posedge clk or negedge rst_n) begin
 if(~rst_n) tx_data_latch<=8'd0;
 else if(state==IDLE && tx_data_valid && tx_data_ready) tx_data_latch<=tx_data;
 end
 
 //Bit Counter
 always @(posedge clk or negedge rst_n) begin
 if(~rst_n) bit_count<=3'd0;
 else if(state==SEND_BYTE) 
        if(cycle_count==CYCLE-1) bit_count<=bit_count + 3'd1;
        else bit_count<=bit_count;
 else bit_count<=3'd0;
 end
 
// Baud Rate cycle counter
 always @(posedge clk or negedge rst_n) begin
 if(~rst_n) cycle_count<=16'd0;
 else if(state == IDLE || cycle_count==CYCLE-1)
            cycle_count<=16'd0;
else cycle_count<=cycle_count + 16'd1;
end

//Registered TX output 
always @(posedge clk or negedge rst_n) begin
if(~rst_n) tx_reg<=1'b1;
else case(state)
        IDLE,STOP: tx_reg<=1'b1;
        START: tx_reg<=1'b0;
        SEND_BYTE: tx_reg<= tx_data_latch[bit_count];
        default:tx_reg<=1'b1;
        endcase
 end
        

    
    
endmodule
