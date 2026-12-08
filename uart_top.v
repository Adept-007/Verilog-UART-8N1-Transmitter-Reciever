`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 11:39:39
// Design Name: 
// Module Name: uart_top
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


module uart_top  #(parameter CLK_FREQ =27,
                 parameter BAUD_RATE=115200)(
            input clk,
            input rst_n,
            input [7:0] tx_data,
            input tx_data_valid,
            output [7:0] rxByte,
            output byteReady,
            output tx_data_ready
);
    
    wire uart_line;
    uart_tx #(.CLK_FREQ(CLK_FREQ),
              .BAUD_RATE(BAUD_RATE)) 
              Transmitter(.clk(clk),
                        .rst_n(rst_n),
                        .tx_data(tx_data),
                        .tx_data_valid(tx_data_valid),
                        .tx_data_ready(tx_data_ready),
                        .tx_pin(uart_line)
                        );
   uart_rx #(.CLK_FREQ(CLK_FREQ),
              .BAUD_RATE(BAUD_RATE))
              Reciever(.clk(clk),
                    .rst_n(rst_n),
                    .uartRx(uart_line),
                    .rxByte(rxByte),
                    .byteReady(byteReady)
                    );
endmodule
