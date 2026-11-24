#!/usr/bin/env python3
"""
Minimal Canon PTP tool: read device info, or run Canon's EnableBootDisk /
DisableBootDisk eventprocs (what MLinstall's "Enable/Disable Custom Boot" does),
without MLinstall's remote-mode / event-dump setup.

    sudo python3 canon_bootdisk.py info      # read-only: model, firmware, opcode support
    sudo python3 canon_bootdisk.py enable    # run EnableBootDisk
    sudo python3 canon_bootdisk.py disable   # run DisableBootDisk (undo)

Protocol details follow MLinstall (github.com/petabyt/mlinstall, src/canon.c):
  0x9050 EnableEventProc (sent 3x, only if the camera lists it)
  0x9052 ExecuteEventProc(params 0, 0) + data: b"Name\\0" + u32 nargs=0 + u32 nlong=0
Needs: pip/apt python3-usb (pyusb) and libusb-1.0.
"""
import struct
import sys
import time

import usb.core
import usb.util

CANON_VID = 0x04A9
OC_GetDeviceInfo = 0x1001
OC_OpenSession = 0x1002
OC_CloseSession = 0x1003
OC_EOS_EnableEventProc = 0x9050
OC_EOS_ExecuteEventProc = 0x9052
RC_OK = 0x2001
RC_SessionAlreadyOpen = 0x201E

CT_COMMAND, CT_DATA, CT_RESPONSE = 1, 2, 3
TIMEOUT = 5000


class PTP:
    def __init__(self):
        self.dev = usb.core.find(idVendor=CANON_VID)
        if self.dev is None:
            sys.exit("No Canon USB device found. Is the camera on, plugged in, and attached to WSL (usbipd attach)?")
        try:
            if self.dev.is_kernel_driver_active(0):
                self.dev.detach_kernel_driver(0)
        except (NotImplementedError, usb.core.USBError):
            pass
        try:
            self.dev.set_configuration()
        except usb.core.USBError:
            pass  # already configured
        cfg = self.dev.get_active_configuration()
        intf = None
        for i in cfg:
            if i.bInterfaceClass == 6:  # Still Image (PTP)
                intf = i
                break
        if intf is None:
            sys.exit("Canon device has no PTP interface")
        usb.util.claim_interface(self.dev, intf.bInterfaceNumber)
        self.intf = intf
        self.ep_out = usb.util.find_descriptor(intf, custom_match=lambda e:
            usb.util.endpoint_direction(e.bEndpointAddress) == usb.util.ENDPOINT_OUT and
            usb.util.endpoint_type(e.bmAttributes) == usb.util.ENDPOINT_TYPE_BULK)
        self.ep_in = usb.util.find_descriptor(intf, custom_match=lambda e:
            usb.util.endpoint_direction(e.bEndpointAddress) == usb.util.ENDPOINT_IN and
            usb.util.endpoint_type(e.bmAttributes) == usb.util.ENDPOINT_TYPE_BULK)
        self.tid = 0

    def _send(self, ctype, code, payload=b"", params=()):
        hdr = struct.pack("<IHHI", 12 + 4 * len(params) + len(payload), ctype, code, self.tid)
        self.ep_out.write(hdr + b"".join(struct.pack("<I", p) for p in params) + payload, TIMEOUT)

    def _recv(self):
        buf = bytes(self.ep_in.read(512, TIMEOUT))
        length, ctype, code, tid = struct.unpack_from("<IHHI", buf)
        while len(buf) < length:
            buf += bytes(self.ep_in.read(max(512, length - len(buf)), TIMEOUT))
        return ctype, code, buf[12:length]

    def transact(self, code, params=(), data_out=None):
        self.tid += 1
        self._send(CT_COMMAND, code, params=params)
        if data_out is not None:
            self._send(CT_DATA, code, payload=data_out)
        data_in = b""
        while True:
            ctype, rcode, body = self._recv()
            if ctype == CT_DATA:
                data_in += body
            elif ctype == CT_RESPONSE:
                return rcode, data_in

    def close(self):
        usb.util.release_interface(self.dev, self.intf.bInterfaceNumber)
        usb.util.dispose_resources(self.dev)


def ptp_string(buf, off):
    n = buf[off]
    s = buf[off + 1: off + 1 + 2 * n].decode("utf-16-le").rstrip("\x00")
    return s, off + 1 + 2 * n


def ptp_u16_array(buf, off):
    (n,) = struct.unpack_from("<I", buf, off)
    vals = list(struct.unpack_from("<%dH" % n, buf, off + 4))
    return vals, off + 4 + 2 * n


def parse_device_info(buf):
    off = 0
    std, vext, vver = struct.unpack_from("<HIH", buf, off); off += 8
    vdesc, off = ptp_string(buf, off)
    (fmode,) = struct.unpack_from("<H", buf, off); off += 2
    ops, off = ptp_u16_array(buf, off)
    events, off = ptp_u16_array(buf, off)
    props, off = ptp_u16_array(buf, off)
    capf, off = ptp_u16_array(buf, off)
    imgf, off = ptp_u16_array(buf, off)
    manuf, off = ptp_string(buf, off)
    model, off = ptp_string(buf, off)
    version, off = ptp_string(buf, off)
    serial, off = ptp_string(buf, off)
    return dict(manufacturer=manuf, model=model, version=version, ops=ops)


def evproc_payload(name):
    return name.encode() + b"\x00" + struct.pack("<I", 0) + struct.pack("<I", 0)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "info"
    if mode not in ("info", "enable", "disable"):
        sys.exit(__doc__)

    p = PTP()
    rc, data = p.transact(OC_GetDeviceInfo)
    if rc != RC_OK:
        sys.exit(f"GetDeviceInfo failed: {rc:#06x}")
    info = parse_device_info(data)
    ops = set(info["ops"])
    print(f"Model:    {info['manufacturer']} {info['model']}")
    print(f"Firmware: {info['version']}")
    print(f"0x9050 EnableEventProc:  {'yes' if OC_EOS_EnableEventProc in ops else 'no'}")
    print(f"0x9052 ExecuteEventProc: {'yes' if OC_EOS_ExecuteEventProc in ops else 'no'}")
    print("Canon ops 0x90xx:", " ".join(f"{o:#06x}" for o in sorted(o for o in ops if o >> 8 == 0x90)))

    if mode == "info":
        p.close()
        return
    if "2000D" not in info["model"] and "T7" not in info["model"] and "X90" not in info["model"] and "1500D" not in info["model"]:
        sys.exit("This is not a 2000D / Rebel T7 - refusing.")
    if OC_EOS_ExecuteEventProc not in ops:
        sys.exit("Camera does not offer ExecuteEventProc (0x9052); cannot continue.")

    rc, _ = p.transact(OC_OpenSession, params=(1,))
    if rc not in (RC_OK, RC_SessionAlreadyOpen):
        sys.exit(f"OpenSession failed: {rc:#06x}")
    try:
        if OC_EOS_EnableEventProc in ops:
            for _ in range(3):
                rc, _ = p.transact(OC_EOS_EnableEventProc)
                print(f"EnableEventProc -> {rc:#06x}")
        name = "EnableBootDisk" if mode == "enable" else "DisableBootDisk"
        rc, _ = p.transact(OC_EOS_ExecuteEventProc, params=(0, 0), data_out=evproc_payload(name))
        print(f"{name} -> {rc:#06x} ({'OK' if rc == RC_OK else 'FAILED'})")
    finally:
        p.transact(OC_CloseSession)
        p.close()
    if rc == RC_OK:
        print("Done. Power-cycle the camera (battery out/in) for the change to take effect.")


if __name__ == "__main__":
    main()
