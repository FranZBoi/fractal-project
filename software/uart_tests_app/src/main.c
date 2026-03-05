#include <unistd.h>
#include <string.h>
#include <xstatus.h>
#include <xil_printf.h>
#include "xparameters.h"
#include "xuartlite.h"

static XUartLite uart0;

static int uart_send_str(XUartLite *uart, const char *s)
{
    uint32_t sent = 0;
    uint32_t length = strlen(s);

    while (sent < length) {
        unsigned n = XUartLite_Send(uart, (uint8_t*)(s + sent), length - sent);
        sent += n;
    }

    int count = 0;

    while (XUartLite_IsSending(uart)) {
        count++;
    }

    return XST_SUCCESS;
}

int main(void) {
    int ret = XUartLite_Initialize(&uart0, XPAR_XUARTLITE_0_BASEADDR);
    if (ret != XST_SUCCESS) {
        return XST_FAILURE;
    }
    
	ret = XUartLite_SelfTest(&uart0);
	if (ret != XST_SUCCESS) {
		return XST_FAILURE;
	}

    while (1) {
        u8 buff[2];
        int n = XUartLite_Recv(&uart0, buff, 2);
        if (n > 0) {
            xil_printf("Marche\n");
        }

        ret = uart_send_str(&uart0, "Test send\n");
        if (ret != XST_SUCCESS) {
            return XST_FAILURE;
        }

    }

    return 0;
}
