#include "xparameters.h"
#include "xuartlite.h"
#include "xstatus.h"
#include "xil_printf.h"

static void uart_putc(XUartLite *Uart, u8 c) {
    while (XUartLite_Send(Uart, &c, 1) != 1) {
    }

    while (XUartLite_IsSending(Uart)) {
    }
}

static void uart_puts(XUartLite *Uart, const char *s) {
    while (*s) {
        uart_putc(Uart, (u8)*s);
        s++;
    }
}

static u8 uart_getc(XUartLite *Uart) {
    u8 c;

    while (XUartLite_Recv(Uart, &c, 1) != 1) {
    }

    return c;
}
int main(void) {
    xil_printf("\r\nPrintf OK\r\n");
    XUartLite Uart;
    int Status;
    u8 c;

    Status = XUartLite_Initialize(&Uart, XPAR_XUARTLITE_1_BASEADDR);
    if (Status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    Status = XUartLite_SelfTest(&Uart);
    if (Status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    XUartLite_ResetFifos(&Uart);

    uart_puts(&Uart, "\r\nTesting UARTLite\r\n");
    uart_puts(&Uart, "Waiting chars..\r\n");

    while (1) {
        c = uart_getc(&Uart);
        uart_puts(&Uart, "Received: ");
        uart_putc(&Uart, c);
        uart_puts(&Uart, "\r\n");
    }

    return XST_SUCCESS;
}