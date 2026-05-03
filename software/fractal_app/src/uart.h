#ifndef UART_H
#define UART_H

#include <stdint.h>
#include "xuartlite.h"

// Codes ANSI des flèches (3ème octet après ESC + '[')
#define KEY_UP 'A'
#define KEY_DOWN 'B'
#define KEY_RIGHT 'C'
#define KEY_LEFT 'D'
#define KEY_ZOOM_IN ','
#define KEY_ZOOM_OUT '.'
#define KEY_RESET 'r'
#define KEY_FUNCTION 'f'
#define KEY_VIEW_1 '1'
#define KEY_VIEW_2 '2'
#define KEY_VIEW_3 '3'
#define KEY_VIEW_4 '4'
#define KEY_VIEW_5 '5'
#define KEY_VIEW_6 '6'
#define KEY_VIEW_7 '7'
#define KEY_VIEW_8 '8'
#define KEY_VIEW_9 '9'
#define KEY_PRINT 'p'

extern volatile int render_abort;

int  uart_init(void);
void uart_puts(const char *s);
void uart_printf(const char *fmt, ...);
int  uart_has_data(void);
u8 uart_wait_key(void);
void uart_reset_abort(void);
void uart_flush(void);

#endif // _UART_H_
