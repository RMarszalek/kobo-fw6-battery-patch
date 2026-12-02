-- User patch: fix "battery always 0%" on Kobo firmware 6.x (MTK devices).
-- Bug: firmware 6.0 renamed the battery power_supply node from
-- /sys/class/power_supply/bd71827_bat to /sys/class/power_supply/battery,
-- but KOReader hardcodes the old name for Libra Colour, Clara BW/Colour and Elipsa 2E.
-- With the node missing, the level reads 0%, the device is seen as "always charging",
-- and suspend is skipped forever (so the battery drains while the device looks asleep).
-- See https://github.com/koreader/koreader/issues/16422
-- This patch does nothing if the configured node exists (old firmware, or a fixed KOReader).
-- Priority: 2 (late: Device and its powerd are already initialized)

local Device = require("device")
local logger = require("logger")
local util = require("util")

local renamed = "/sys/class/power_supply/battery"

if not Device:isKobo() then
    return
end

local powerd = Device.powerd
if not powerd or not Device.battery_sysfs then
    return
end

if util.pathExists(Device.battery_sysfs) then
    -- The configured node is fine, nothing to fix.
    return
end

if not util.pathExists(renamed .. "/capacity") then
    logger.warn("Battery sysfs fix: neither", Device.battery_sysfs, "nor", renamed, "exists, leaving things alone")
    return
end

logger.info("Battery sysfs fix: switching from", Device.battery_sysfs, "to", renamed)

Device.battery_sysfs = renamed
powerd.battery_sysfs = renamed
-- These two are computed once in KoboPowerD:init(), so they have to be updated too.
powerd.batt_capacity_file = renamed .. "/capacity"
powerd.is_charging_file = renamed .. "/status"

-- Drop the 0% that was cached while the path was wrong.
powerd:invalidateCapacityCache()

-- Device:init() already set the charging LED based on the bogus "always charging" state,
-- so recompute it now that the real status is readable.
if Device:canToggleChargingLED() then
    Device:setupChargingLED()
end
