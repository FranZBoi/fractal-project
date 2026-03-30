#include "xparameters.h"
#include <stdint.h>
#include "xil_exception.h"
#include "xil_printf.h"
#include "xintc.h"
#include "xstatus.h"
#include "fractal.h"
#include "timer.h"

#define FRACTAL_INTERRUPT_ID 2

static XIntc Intc;
static fractal_t fractal;
static timer_t timer;

static volatile int frac_done = 0;
static volatile uint32_t frac_status = 0;
static volatile uint32_t frac_result = 0;
static volatile uint32_t frac_start = 0;
static volatile uint32_t frac_stop = 0;

static void fractalIsr(void *CallbackRef) {
    fractal_t *instance = (fractal_t *)CallbackRef;

    frac_stop = timer_getTicks(&timer);
    frac_status = fractal_getStatus(instance);
    frac_result = fractal_getResult(instance);

    fractal_clearDone(instance);

    frac_done = 1;
}

static int SetupInterruptSystem(void) {
    int status = XIntc_Initialize(&Intc, XPAR_XINTC_0_BASEADDR);
    if (status != XST_SUCCESS) {
        return status;
    }

    status = XIntc_Connect(&Intc, FRACTAL_INTERRUPT_ID, (XInterruptHandler)fractalIsr, &fractal);
    if (status != XST_SUCCESS) {
        return status;
    }

    status = XIntc_Start(&Intc, XIN_REAL_MODE);
    if (status != XST_SUCCESS) {
        return status;
    }

    XIntc_Enable(&Intc, FRACTAL_INTERRUPT_ID);

    Xil_ExceptionInit();
    Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_INT, (Xil_ExceptionHandler)XIntc_InterruptHandler, &Intc);
    Xil_ExceptionEnable();

    return XST_SUCCESS;
}

static int run_fractal_measurement(int32_t x, int32_t y, uint32_t iter, uint32_t *result, uint32_t *status_reg, uint32_t *elapsed_ticks, uint64_t *elapsed_us) {
    frac_done = 0;
    frac_status = 0;
    frac_result = 0;
    frac_start = 0;
    frac_stop = 0;

    fractal_setInput(&fractal, x, y, iter);

    frac_start = timer_getTicks(&timer);
    fractal_start(&fractal, 1);

    while (!frac_done) {
        ;
    }

    if (result != NULL) {
        *result = frac_result;
    }
    if (status_reg != NULL) {
        *status_reg = frac_status;
    }
    if (elapsed_ticks != NULL) {
        *elapsed_ticks = timer_elapsedTicks(frac_start, frac_stop);
    }
    if ((elapsed_us != NULL) && (elapsed_ticks != NULL)) {
        *elapsed_us = timer_ticksToUs(&timer, *elapsed_ticks);
    }

    return XST_SUCCESS;
}

int main(void) {
    uint32_t result;
    uint32_t status_reg;
    uint32_t elapsed_ticks;
    uint64_t elapsed_us;

    fractal_init(&fractal, XPAR_FRACTAL_COPROCESSOR_0_BASEADDR);

    int status = timer_init(&timer, XPAR_XTMRCTR_0_BASEADDR, XPAR_XTMRCTR_0_CLOCK_FREQUENCY, 0);
    if (status != XST_SUCCESS) {
        xil_printf("Timer setup failed: %d\n", status);
        return -1;
    }

    status = SetupInterruptSystem();
    if (status != XST_SUCCESS) {
        xil_printf("Interrupt setup failed: %d\n", status);
        return -1;
    }

    status = run_fractal_measurement(294158067, -162503029, 10000, &result, &status_reg, &elapsed_ticks, &elapsed_us);
    if (status != XST_SUCCESS) {
        xil_printf("fractal run failed: %d\n", status);
        return -1;
    }

    xil_printf("IRQ received\n");
    xil_printf("status      : 0x%08lx\n", (unsigned long)status_reg);
    xil_printf("result      : %lu\n", (unsigned long)result);
    xil_printf("Elapsed tick: %lu\n", (unsigned long)elapsed_ticks);
    xil_printf("Elapsed us  : %llu\n", elapsed_us);

    while (1) {
    }
}
