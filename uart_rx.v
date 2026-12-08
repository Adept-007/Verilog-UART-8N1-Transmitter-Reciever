`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 11:39:39
// Design Name: 
// Module Name: uart_rx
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


module uart_rx #(parameter CLK_FREQ=27,
                 parameter BAUD_RATE=115200)(
                input clk,
                input rst_n,
                input uartRx,
                output reg [7:0] rxByte,
                output reg byteReady
);
localparam DELAY=(CLK_FREQ*1000000)/BAUD_RATE;
localparam HALF_DELAY=(DELAY/2);
localparam CNT_W=$clog2(DELAY);
localparam IDLE=0,
           START_BIT=1,
           READ_WAIT=2,
           READ=3,
           STOP_BIT=4;
           
reg [CNT_W - 1:0] rx_counter;
reg [7:0] dataIn;
reg [2:0] bit_number;
reg [2:0] state;
//2-FF Synchronizer to prevent metastability on external uartRx
reg uartRx_sync1,uartRx_sync2;
always @(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
            uartRx_sync1<=1'b1;
            uartRx_sync2<=1'b1;
            end
    else begin
            uartRx_sync1<=uartRx;
            uartRx_sync2<=uartRx_sync1;
            end
end
            
  always @(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    state<=IDLE;
    rx_counter<=0;
    bit_number<=0;
    dataIn<=0;
    rxByte<=0;
    byteReady<=0;
    end
 else 
        begin
            byteReady<=1'b0;
                case(state)
                IDLE: 
                        begin
                            if(uartRx_sync2==1'b0) begin
                                    state<= START_BIT;
                                    rx_counter<=0;
                                    bit_number<=0;
                             end
                        end
               
                START_BIT:  begin
                            if(rx_counter==HALF_DELAY-1) begin
                                if(uartRx_sync2==1'b0) begin
                                    state<=READ_WAIT;
                                    rx_counter<=0;
                                    end
                                else begin
                                    state<=IDLE;
                                    rx_counter<=0;
                                   end
                                end
                            else rx_counter<=rx_counter + 1'b1;
                          end
                 
                 READ_WAIT: begin
                                if(rx_counter==DELAY-2) begin
                                    state<=READ;
                                   end
                                else rx_counter<=rx_counter+1'b1;
                            end
                            
                 READ: begin
                            rx_counter<=0;
                            dataIn<={uartRx_sync2,dataIn[7:1]};
                            bit_number<=bit_number+1'b1;
                            if(bit_number==3'd7) state<=STOP_BIT;
                            else state<=READ_WAIT;
                         end
                         
                STOP_BIT: begin
                            if(rx_counter==DELAY-1) begin
                                state<=IDLE;
                                rx_counter<=0;
                                if(uartRx_sync2==1'b1) begin
                                    rxByte<=dataIn;
                                    byteReady<=1'b1;
                                    end
                            end
                           else rx_counter<=rx_counter+1'b1;
                         end
                 
                 default: begin
                                state<=IDLE;
                                rx_counter<=0;
                                bit_number<=0;
                                end
              endcase
              end
end
endmodule
