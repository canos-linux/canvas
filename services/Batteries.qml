pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick
import "../core"

// everything with a battery: this device, the phone, headphones, mouse …
Singleton {
    readonly property var list: {
        const out = []
        if (Power.present) out.push({ name: Lang.t.wBatteryThis, v: Power.percent / 100, charging: !Energy.onBattery })
        if (Config.opt.phone && Phone.main && Phone.main.battery >= 0) out.push({ name: Phone.main.name, v: Phone.main.battery / 100, charging: Phone.main.charging })
        for (const d of UPower.devices.values)
            if (d.ready && !d.isLaptopBattery && d.type !== UPowerDeviceType.LinePower && d.type !== UPowerDeviceType.Battery && d.percentage > 0) out.push({ name: d.model || UPowerDeviceType.toString(d.type), v: d.percentage > 1 ? d.percentage / 100 : d.percentage, charging: false })
        return out.slice(0, 4)
    }
}
