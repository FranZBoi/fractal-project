#include "uart.h"
#include "xparameters.h"
#include "xuartlite.h"
#include "xil_exception.h"
#include "xstatus.h"
#include "interruption.h"

volatile int render_abort = 0;

#define RX_BUF_SIZE 16

static volatile u8 rx_buf[RX_BUF_SIZE];
static volatile int rx_head = 0;
static volatile int rx_tail = 0;
static u8 rx_byte;

static XUartLite uart;

/* ---- ISR ---- */

static void recv_handler(void *ref, unsigned int byte_count) {
    (void)ref;
    (void)byte_count;

    if (rx_byte == 0x1B ||
        rx_byte == KEY_ZOOM_IN ||
        rx_byte == KEY_ZOOM_OUT ||
        rx_byte == KEY_RESET ||
        rx_byte == KEY_FUNCTION ||
        rx_byte == KEY_PRINT ||
        (rx_byte >= '1' && rx_byte <= '9'))
        render_abort = 1;

    int next = (rx_head + 1) % RX_BUF_SIZE;
    if (next != rx_tail) {
        rx_buf[rx_head] = rx_byte;
        rx_head = next;
    }

    XUartLite_Recv(&uart, &rx_byte, 1);
}

static void send_handler(void *ref, unsigned int byte_count) {
    (void)ref;
    (void)byte_count;
}

/* ---- Buffer interne ---- */

static int buf_getc(void) {
    if (rx_head == rx_tail) return -1;
    u8 c = rx_buf[rx_tail];
    rx_tail = (rx_tail + 1) % RX_BUF_SIZE;
    return (int)c;
}

static int buf_getc_wait(void) {
    int c;
    while ((c = buf_getc()) < 0) { ; }
    return c;
}

/* ---- API publique ---- */

int uart_has_data(void) {
    return rx_head != rx_tail;
}

void uart_puts(const char *s) {
    while (*s) {
        u8 c = (u8)*s++;
        while (XUartLite_Send(&uart, &c, 1) != 1) {}
        while (XUartLite_IsSending(&uart)) {}
    }
}

u8 uart_wait_key(void) {
    while (1) {
        int c = buf_getc();
        if (c < 0) continue;

        if (c == 0x1B) {
            if (buf_getc_wait() != '[') continue;
            c = buf_getc_wait();
            if (c == KEY_UP || c == KEY_DOWN || c == KEY_LEFT || c == KEY_RIGHT)
                return (u8)c;
            continue;
        }

        if (c == KEY_ZOOM_IN || c == KEY_ZOOM_OUT ||
            c == KEY_RESET   || c == KEY_FUNCTION ||
            c == KEY_PRINT   || (c >= '1' && c <= '9'))
            return (u8)c;
    }
}

int uart_init(void) {
    int s;

    s = XUartLite_Initialize(&uart, XPAR_XUARTLITE_0_BASEADDR);
    if (s != XST_SUCCESS) return XST_FAILURE;

    interrupt_register(XPAR_FABRIC_XUARTLITE_0_INTR,
                       (XInterruptHandler)XUartLite_InterruptHandler,
                       (void *)&uart);
    interrupt_enable(XPAR_FABRIC_XUARTLITE_0_INTR);

    XUartLite_SetRecvHandler(&uart, recv_handler, &uart);
    XUartLite_SetSendHandler(&uart, send_handler, &uart);
    XUartLite_EnableInterrupt(&uart);

    XUartLite_Recv(&uart, &rx_byte, 1);
    return XST_SUCCESS;
}

void uart_reset_abort(void) {
    render_abort = 0;
}

void uart_flush(void) {
    rx_head = rx_tail;
}