// SPDX-License-Identifier: GPL-3.0-or-later
// Overrides the SDK pad_board.cc for this core (--src finds app/lib first).
//
// XInput (Xbox 360) is claimed only while usb_xinput's cap_pad is true. The stock
// path sets that in pad_lib_core, which runs after USB has often already enumerated
// the pad — then the interface stays unclaimed until an unplug/replug. This core
// always has [pad], so enable the claim in init (before/during enum) and reinstall
// any still-undriven interfaces once the descriptor is known.
#include "pad.h"
#include "board.h"
#include "desc.h"
#include "descrec.h"
#include "FreeRTOS.h"
#include "task.h"
#include "usb_hid.h"
#include "usb_xinput.h"
#include "usb_base.h"
#include "usb_device.h"
#include "usb_hub.h"
#include <stdio.h>

class BoardPadCrit : public MouseCrit {
public:
    void enter() { portENTER_CRITICAL(); }
    void leave() { portEXIT_CRITICAL(); }
};

static const UsbPadSink g_pad_sink = { pad_attach, pad_report, pad_detach };
static bool g_xi_on = false;

static void reclaim_tree(UsbDevice *dev)
{
    if (!dev) {
        return;
    }
    for (int i = 0; i < dev->num_interfaces; i++) {
        UsbInterface *intf = dev->interfaces[i];
        if (!intf) {
            continue;
        }
        if (!intf->getDriver()) {
            printf("[pad] reclaim: %04X:%04X iface %d (missed XInput claim)\n",
                   dev->vendorID, dev->productID, intf->getInterfaceDescriptor()->interface_number);
            intf->install();
            continue;
        }
        const struct t_interface_descriptor *id = intf->getInterfaceDescriptor();
        if (id && id->interface_class == 0x09) {
            UsbHubDriver *hub = (UsbHubDriver *)intf->getDriver();
            for (int c = 0; c < 7; c++) {
                reclaim_tree(hub->getChild(c));
            }
        }
    }
}

static void set_xinput(bool on)
{
    usb_xinput_set_sink(&g_pad_sink, on);
    if (on && !g_xi_on) {
        reclaim_tree(usb2.rootDevice);
    }
    g_xi_on = on;
}

void pad_lib_init(const BoardProfile &)
{
    static BoardPadCrit crit;
    pad_set_crit(&crit);
    usb_hid_set_pad_sink(&g_pad_sink);
    // Claim from init: USB enumerates in the background before pad_lib_core runs.
    set_xinput(true);
}

void pad_lib_core(CoreCtx *, const CoreDesc *d, const DescRecord *rec)
{
    bool want = desc_has_capability(d, "pad") || (d && d->pad) || (rec && rec->has_pad);
    set_xinput(want);
}
