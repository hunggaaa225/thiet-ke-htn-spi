#include <string.h>
#include "sleep.h"
#include "xparameters.h"
#include "xil_io.h"
#include "xil_printf.h"

#ifndef XPAR_SPIM_IP_0_S00_AXI_BASEADDR
#error "Update the Vitis platform with the new XSA and rebuild the BSP."
#endif

#define SPIM_BASE XPAR_SPIM_IP_0_S00_AXI_BASEADDR
#define SPIS_BASE XPAR_SPIS_IP_0_S00_AXI_BASEADDR

#define TX_DATA   0x00U
#define TX_CTRL   0x04U
#define TX_STATUS 0x08U
#define TX_START  0x01U
#define TX_BUSY   0x01U
#define TX_DONE   0x02U

#define RX_DATA     0x00U
#define RX_STATUS   0x04U
#define RX_CLEAR    0x08U
#define RX_READY    0x01U
#define OVERRUN     0x02U
#define FRAME_ERROR 0x04U
#define RX_FLAGS    (RX_READY | OVERRUN | FRAME_ERROR)

#define POLL_US    1000U
#define POLL_LIMIT 250U

static unsigned int read_line(char *line, unsigned int capacity)
{
    unsigned int length = 0U;
    unsigned int extra = 0U;

    for (;;) {
        const char ch = inbyte();

        if (ch == '\r' || ch == '\n') {
            if (length == 0U && extra == 0U)
                continue;

            outbyte('\r');
            outbyte('\n');
            line[length] = '\0';
            return extra == 0U ? length : 0U;
        }

        if (ch == '\b' || ch == '\x7f') {
            if (extra != 0U)
                --extra;
            else if (length != 0U)
                --length;
            else
                continue;

            xil_printf("\b \b");
        } else if (ch >= ' ' && ch <= '~') {
            if (length + 1U < capacity)
                line[length++] = ch;
            else
                ++extra;

            outbyte(ch);
        }
    }
}

static int hex_digit(char ch)
{
    if (ch >= '0' && ch <= '9')
        return ch - '0';
    if (ch >= 'A' && ch <= 'F')
        return ch - 'A' + 10;
    if (ch >= 'a' && ch <= 'f')
        return ch - 'a' + 10;
    return -1;
}

static int wait_tx_status(u32 mask, u32 expected)
{
    for (u32 i = 0U; i < POLL_LIMIT; ++i) {
        if ((Xil_In32(SPIM_BASE + TX_STATUS) & mask) == expected)
            return 1;

        usleep(POLL_US);
    }
    return 0;
}

static void send_and_check(u32 tx_byte)
{
    u32 status = 0U;
    u32 rx_byte = 0U;

    if (!wait_tx_status(TX_BUSY, 0U)) {
        xil_printf("TIMEOUT: SPI master is still busy\r\n");
        return;
    }

    Xil_Out32(SPIS_BASE + RX_CLEAR, RX_FLAGS);
    Xil_Out32(SPIM_BASE + TX_DATA, tx_byte);
    Xil_Out32(SPIM_BASE + TX_CTRL, TX_START);
    xil_printf("TX = 0x%02x\r\n", tx_byte);

    if (!wait_tx_status(TX_BUSY | TX_DONE, TX_DONE)) {
        xil_printf("TIMEOUT: SPI master did not finish\r\n");
        return;
    }

    for (u32 i = 0U; i < POLL_LIMIT; ++i) {
        status = Xil_In32(SPIS_BASE + RX_STATUS) & RX_FLAGS;
        if (status != 0U)
            break;

        usleep(POLL_US);
    }

    if (status == 0U) {
        xil_printf("TIMEOUT: SPI slave did not receive a frame\r\n");
        return;
    }

    if ((status & RX_READY) != 0U)
        rx_byte = Xil_In32(SPIS_BASE + RX_DATA) & 0xFFU;

    Xil_Out32(SPIS_BASE + RX_CLEAR, status);

    if ((status & RX_READY) != 0U) {
        if (rx_byte == tx_byte)
            xil_printf("RX = 0x%02x [OK]\r\n", rx_byte);
        else
            xil_printf("RX = 0x%02x [DATA_MISMATCH, expected 0x%02x]\r\n",
                       rx_byte, tx_byte);
    }

    if ((status & FRAME_ERROR) != 0U)
        xil_printf("FRAME_ERROR: expected 8 SCLK rising edges\r\n");

    if ((status & OVERRUN) != 0U)
        xil_printf("OVERRUN: unread byte retained\r\n");
}

static void demo_overrun(void)
{
    static const u32 bytes[] = {0x06U, 0xA5U};

    if (!wait_tx_status(TX_BUSY, 0U)) {
        xil_printf("TIMEOUT: SPI master is still busy\r\n");
        return;
    }

    Xil_Out32(SPIS_BASE + RX_CLEAR, RX_FLAGS);

    /* Leave READY set after the first frame so the second causes overrun. */
    for (u32 i = 0U; i < sizeof bytes / sizeof bytes[0]; ++i) {
        Xil_Out32(SPIM_BASE + TX_DATA, bytes[i]);
        Xil_Out32(SPIM_BASE + TX_CTRL, TX_START);
        xil_printf("TX = 0x%02x\r\n", bytes[i]);

        if (!wait_tx_status(TX_BUSY | TX_DONE, TX_DONE)) {
            xil_printf("TIMEOUT: SPI master did not finish\r\n");
            return;
        }
    }

    const u32 status = Xil_In32(SPIS_BASE + RX_STATUS) & RX_FLAGS;
    const u32 saved_byte = Xil_In32(SPIS_BASE + RX_DATA) & 0xFFU;

    Xil_Out32(SPIS_BASE + RX_CLEAR, status);

    xil_printf("STATUS = 0x%02x, RX_DATA = 0x%02x\r\n", status, saved_byte);

    if (status == (RX_READY | OVERRUN) && saved_byte == bytes[0])
        xil_printf("PASS: OVERRUN, first byte retained\r\n");
    else
        xil_printf("FAIL: expected STATUS=0x03 and RX_DATA=0x06\r\n");
}

int main(void)
{
    char line[16];

    xil_printf("\r\nSPI_DEMO v2 - type SEND 06, SEND A5 or OVERRUN\r\n");

    for (;;) {
        xil_printf("> ");

        const unsigned int length = read_line(line, sizeof line);
        if (length == 7U && strcmp(line, "OVERRUN") == 0) {
            demo_overrun();
            continue;
        }

        if (length != 7U || line[0] != 'S' || line[1] != 'E' ||
            line[2] != 'N' || line[3] != 'D' || line[4] != ' ') {
            xil_printf("Usage: SEND XX (two hex digits)\r\n");
            continue;
        }

        const int high = hex_digit(line[5]);
        const int low = hex_digit(line[6]);
        if (high < 0 || low < 0) {
            xil_printf("Usage: SEND XX (two hex digits)\r\n");
            continue;
        }

        send_and_check(((u32)high << 4) | (u32)low);
    }
}
