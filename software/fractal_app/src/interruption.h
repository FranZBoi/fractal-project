#ifndef INTERRUPTION_H
#define INTERRUPTION_H

#include <stdint.h>
#include "xstatus.h"
#include "xil_exception.h"

int interrupt_init(void);
int interrupt_register(uint8_t interrupt_id, XInterruptHandler callback, void *arg);
void interrupt_enable(uint8_t interrupt_id);
void interrupt_disable(uint8_t interrupt_id);

#endif