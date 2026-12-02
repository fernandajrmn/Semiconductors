interface interrupt_if(input logic clk);

    logic [7:0] irq;

    logic       mask_we;
    logic [7:0] mask_wdata;

    logic       event_valid;
    logic [2:0] event_id;
    logic       event_ack;

    logic       fifo_full;

    // Lado del controlador
    modport controller (
        input  clk,
        input  irq,
        input  mask_we,
        input  mask_wdata,
        input  event_ack,

        output event_valid,
        output event_id,
        output fifo_full
    );

    // Lado del procesador
    modport processor (
        input  clk,
        output irq,
        output mask_we,
        output mask_wdata,
        output event_ack,

        input  event_valid,
        input  event_id,
        input  fifo_full
    );

endinterface