#include "interruption.h"
#include "xparameters.h"
#include "xintc.h"

static XIntc intc;

int interrupt_init(void) {
    int status = XIntc_Initialize(&intc, XPAR_XINTC_0_BASEADDR);
    if (status != XST_SUCCESS) {
        return status;
    }

    status = XIntc_Start(&intc, XIN_REAL_MODE);
    if (status != XST_SUCCESS) {
        return status;
    }

    Xil_ExceptionInit();
    Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_INT, (Xil_ExceptionHandler)XIntc_InterruptHandler, &intc);
    Xil_ExceptionEnable();

    return XST_SUCCESS;
}

int interrupt_register(uint8_t interrupt_id, XInterruptHandler callback, void *arg) {
    return XIntc_Connect(&intc, interrupt_id, callback, arg);
}

void interrupt_enable(uint8_t interrupt_id) {
    XIntc_Enable(&intc, interrupt_id);
}

void interrupt_disable(uint8_t interrupt_id) {
    XIntc_Disable(&intc, interrupt_id);
}
