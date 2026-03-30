#ifndef UART_H
#define UART_H

#include <stdint.h>
#include "xuartlite.h"  /* pour le type u8 */

// Codes ANSI des flèches (3ème octet après ESC + '[')
#define KEY_UP 'A'
#define KEY_DOWN 'B'
#define KEY_RIGHT 'C'
#define KEY_LEFT 'D'
#define KEY_ZOOM_IN ','
#define KEY_ZOOM_OUT '.'
#define KEY_RESET 'r'
#define KEY_FUNCTION 'f'

extern volatile int render_abort;

int  uart_init(void);
void uart_puts(const char *s);
int  uart_has_data(void);
u8 uart_wait_key(void);
void uart_reset_abort(void);
void uart_flush(void);

#endif // _UART_H_
