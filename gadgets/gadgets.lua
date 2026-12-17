-- Shared data helpers for the Rainmeter-"Gadgets"-style Conky panels.
require 'cairo'
pcall(require, 'cairo_xlib')

local HOME = os.getenv('HOME')
local DIR = (debug.getinfo(1, 'S').source:match('^@(.*)/[^/]*$')) or '.'
local okc, CFG = pcall(dofile, DIR .. '/config.lua')
if not okc or type(CFG) ~= 'table' then CFG = {} end
local CACHE = HOME .. '/.cache/conky-gadgets'
os.execute('mkdir -p ' .. CACHE)

function RM_read_file(p)
  local f = io.open(p, 'r'); if not f then return nil end
  local s = f:read('*a'); f:close(); return s
end

-- Run a shell command in the background at most every `every` seconds; results land in CACHE/<name>.
local last_run = {}
function RM_refresh(name, every, cmd)
  local now = os.time()
  if not last_run[name] or now - last_run[name] >= every then
    last_run[name] = now
    os.execute('(' .. cmd .. ') > ' .. CACHE .. '/' .. name .. '.tmp 2>/dev/null && mv ' .. CACHE .. '/' .. name .. '.tmp ' .. CACHE .. '/' .. name .. ' &')
  end
  return RM_read_file(CACHE .. '/' .. name) or ''
end

-- GPU (nvidia-smi, every 2 s)
local gpu_keys = {'name', 'clk', 'memclk', 'used', 'free', 'total', 'temp', 'util', 'fan', 'power'}
function conky_gpu(key)
  local s = RM_refresh('gpu', 2, 'nvidia-smi --query-gpu=name,clocks.gr,clocks.mem,memory.used,memory.free,memory.total,temperature.gpu,utilization.gpu,fan.speed,power.draw --format=csv,noheader,nounits')
  local vals = {}
  for v in (s:gsub('%s+$', '') .. ','):gmatch('%s*([^,]*),') do vals[#vals + 1] = v end
  local t = {}
  for i, k in ipairs(gpu_keys) do t[k] = vals[i] or '' end
  t.name = t.name:gsub('NVIDIA ', '')
  if key:match('_raw$') then return tonumber(t[key:sub(1, -5)]) or 0 end
  local used, total = tonumber(t.used) or 1, tonumber(t.total) or 1
  if key == 'vram_pct' then return string.format('%d', math.floor(used * 100 / total + 0.5)) end
  if key == 'used' or key == 'free' or key == 'total' then return string.format('%.2f GB', (tonumber(t[key]) or 0) / 1024) end
  if key == 'temp' or key == 'util' or key == 'fan' then return string.format('%d', math.floor((tonumber(t[key]) or 0) + 0.5)) end
  if key == 'power' then return string.format('%.0f W', tonumber(t.power) or 0) end
  return t[key] or ''
end

-- Core temperature of logical CPU n (1-based), via topology core_id -> coretemp "Core X".
local core_temp_input = nil
local function map_core_temps()
  core_temp_input = {}
  local p = io.popen('grep -H "" /sys/class/hwmon/hwmon*/temp*_label 2>/dev/null')
  for line in p:lines() do
    local file, label = line:match('^(.-)_label:(.*)$')
    local id = label and label:match('^Core (%d+)$')
    if id and file:find('hwmon') and (RM_read_file(file:gsub('temp%d+$', 'name')) or ''):match('coretemp') then
      core_temp_input[tonumber(id)] = file .. '_input'
    end
  end
  p:close()
end
function conky_coretemp(n)
  if core_temp_input == nil then map_core_temps() end
  local cid = tonumber(RM_read_file('/sys/devices/system/cpu/cpu' .. (tonumber(n) - 1) .. '/topology/core_id') or '')
  local f = cid and core_temp_input[cid]
  local v = f and tonumber(RM_read_file(f) or '')
  return v and string.format('%d', v / 1000) or '--'
end
function conky_pkgtemp()
  if core_temp_input == nil then map_core_temps() end
  for _, f in pairs(core_temp_input) do
    local v = tonumber(RM_read_file((f:gsub('temp%d+_input$', 'temp1_input'))) or '')
    if v then return string.format('%d', math.floor(v / 1000)) end
  end
  return '--'
end
-- Average of the coretemp "Core N" readings (same metric as HWiNFO's "Core Temperatures").
function conky_coreavgtemp()
  if core_temp_input == nil then map_core_temps() end
  local sum, n = 0, 0
  for _, f in pairs(core_temp_input) do
    local v = tonumber(RM_read_file(f) or '')
    if v then sum = sum + v; n = n + 1 end
  end
  return n > 0 and string.format('%d', math.floor(sum / n / 1000 + 0.5)) or '--'
end
-- Network extras
function conky_extip() return (RM_refresh('extip', 1800, 'curl -s -m 8 https://api.ipify.org'):gsub('%s+$', '')) end
function conky_ping()
  local s = RM_refresh('ping', 10, "ping -c1 -W2 " .. (CFG.ping_host or '1.1.1.1') .. " | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p'")
  local v = tonumber(s); return v and string.format('%d ms', math.floor(v + 0.5)) or '-- ms'
end
local peak = 0
function conky_netpeak(iface)
  local v = tonumber(conky_parse('${downspeedf ' .. iface .. '}')) or 0  -- KiB/s
  if v > peak then peak = v end
  return string.format('%.1f Mbit/s', peak * 8 * 1024 / 1e6)
end
function conky_mbit(dir, iface)
  local v = tonumber(conky_parse('${' .. dir .. 'speedf ' .. iface .. '}')) or 0
  return string.format('%.3f Mbit/s', v * 8 * 1024 / 1e6)
end

-- Clock extras
function conky_quarter() return tostring(math.floor((tonumber(os.date('%m')) - 1) / 3) + 1) end
local function dhms(s)
  s = math.max(0, math.floor(s))
  return string.format('%dd %dh %dm %02ds', s // 86400, (s % 86400) // 3600, (s % 3600) // 60, s % 60)
end
function conky_logon()
  local s = RM_refresh('logon', 30, 'ps -o etimes= -C ' .. (CFG.session_process or 'plasmashell') .. ' | head -1')
  local v = tonumber(s); if not v then return '--' end
  return dhms(v + (os.time() - (last_run['logon'] or os.time())))
end
function conky_uptime()
  local v = tonumber((RM_read_file('/proc/uptime') or ''):match('^(%S+)')); return v and dhms(v) or '--'
end
function conky_newyear()
  local y = tonumber(os.date('%Y')) + 1
  return dhms(os.time({year = y, month = 1, day = 1, hour = 0}) - os.time())
end
function conky_nextyear() return tostring(tonumber(os.date('%Y')) + 1) end

-- Weather (open-meteo, no API key; location from config.lua), every 15 min
local wmo = {[0]='Clear', [1]='Mainly clear', [2]='Partly cloudy', [3]='Overcast', [45]='Fog', [48]='Rime fog',
  [51]='Light drizzle', [53]='Drizzle', [55]='Heavy drizzle', [61]='Light rain', [63]='Rain', [65]='Heavy rain',
  [71]='Light snow', [73]='Snow', [75]='Heavy snow', [80]='Showers', [81]='Showers', [82]='Heavy showers',
  [95]='Thunderstorm', [96]='Thunderstorm, hail', [99]='Thunderstorm, hail'}
function conky_weather(key)
  local url = string.format('https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current', tonumber(CFG.latitude) or 0, tonumber(CFG.longitude) or 0)
  local tz = (CFG.timezone or 'auto'):gsub('/', '%%2F')
  local s = RM_refresh('weather', 900, "curl -s -m 10 '" .. url .. "=temperature_2m,apparent_temperature,weather_code,relative_humidity_2m,wind_speed_10m,is_day&daily=temperature_2m_max,temperature_2m_min&timezone=" .. tz .. "&forecast_days=1'")
  local function num(pat) return s:match(pat) end
  local cur = s:match('"current":{(.-)}') or ''
  local daily = s:match('"daily":{(.-)}') or ''
  if key == 'temp' then local v = tonumber(cur:match('"temperature_2m":([%-%d%.]+)')); return v and string.format('%d°C', math.floor(v + 0.5)) or '--' end
  if key == 'feels' then local v = tonumber(cur:match('"apparent_temperature":([%-%d%.]+)')); return v and string.format('%d°', math.floor(v + 0.5)) or '--' end
  if key == 'hum' then return (cur:match('"relative_humidity_2m":([%d%.]+)') or '--') .. '%' end
  if key == 'wind' then return (cur:match('"wind_speed_10m":([%d%.]+)') or '--') .. ' km/h' end
  if key == 'hi' then local v = tonumber(daily:match('"temperature_2m_max":%[([%-%d%.]+)')); return v and string.format('%d°', math.floor(v + 0.5)) or '--' end
  if key == 'lo' then local v = tonumber(daily:match('"temperature_2m_min":%[([%-%d%.]+)')); return v and string.format('%d°', math.floor(v + 0.5)) or '--' end
  if key == 'code' then return tonumber(cur:match('"weather_code":(%d+)')) or -1 end
  if key == 'is_day' then return tonumber(cur:match('"is_day":(%d)')) or 1 end
  if key == 'cond' then local c = tonumber(cur:match('"weather_code":(%d+)')); return c and (wmo[c] or ('Code ' .. c)) or '--' end
  if key == 'updated' then local t = cur:match('"time":"([^"]+)"'); return t and t:gsub('T', ' ') or '--' end
  return ''
end

function conky_ampm() return os.date('%p'):upper() end
function conky_gpuutil() return conky_gpu('util') end
