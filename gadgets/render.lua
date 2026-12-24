-- Rainmeter "Gadgets" (SilverAzide v7.10) ported to Cairo for Conky. Generated layout numbers come from the skin .ini/.inc files
-- (all coordinates below are in skin units; every panel is drawn through a scale matrix = the skin's Scale variable).
-- Look: BgStyle 2 (solid), IBM Plex Sans / Plex Sans Condensed, default palette. User settings live in config.lua.
require 'cairo'
pcall(require, 'cairo_xlib')

local HOME = os.getenv('HOME')
local DIR = (debug.getinfo(1, 'S').source:match('^@(.*)/[^/]*$')) or '.'
local IMG = DIR .. '/img/'
local okc, CFG = pcall(dofile, DIR .. '/config.lua')
if not okc or type(CFG) ~= 'table' then CFG = {} end
local CACHE = HOME .. '/.cache/conky-gadgets'
local FACE, FACEC = 'IBM Plex Sans', 'IBM Plex Sans Condensed'

local function c(r, g, b) return {r / 255, g / 255, b / 255} end
local WHITE, SUB, SUB2 = c(255, 255, 255), c(144, 238, 144), c(255, 246, 42)   -- title / subtitle / subtitle2
local INFO1, INFO2 = c(107, 198, 250), c(201, 205, 209)
local PAL = {c(107, 238, 98), c(255, 246, 42), c(250, 158, 0), c(236, 28, 70), c(199, 36, 199), c(145, 70, 232), c(42, 112, 250),
             c(43, 224, 224), c(121, 182, 62), c(204, 255, 0), c(250, 205, 22), c(191, 100, 55), c(201, 41, 56), c(179, 0, 91),
             c(153, 84, 166), c(99, 125, 217)}
local function pal(i) return PAL[(i - 1) % 16 + 1] end
local GPU_PAL = {c(255, 204, 0), c(107, 238, 98), c(255, 246, 42), c(250, 158, 0), c(236, 28, 70), c(199, 36, 199)}  -- GPU Meter palette on this PC
local DRV_PAL = {c(107, 238, 98), c(255, 246, 42), c(250, 158, 0), c(199, 36, 199), c(199, 36, 199), c(145, 70, 232)}  -- Drives palette (4 changed)
local PAGE = c(255, 204, 0)

-- ---------------------------------------------------------------- primitives
local cr
local CW, CH = 160, 250
local fe, te = cairo_font_extents_t:create(), cairo_text_extents_t:create()

local function setcol(col, a) cairo_set_source_rgba(cr, col[1], col[2], col[3], a or 1) end

local function text(x, y, s, o)
  o = o or {}
  s = tostring(s)
  cairo_select_font_face(cr, o.cond and FACEC or FACE, CAIRO_FONT_SLANT_NORMAL, o.bold and CAIRO_FONT_WEIGHT_BOLD or CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, (o.size or 8) * 96 / 72)
  cairo_font_extents(cr, fe); cairo_text_extents(cr, s, te)
  local w, px = te.x_advance, x
  if o.align == 'r' then px = x - w elseif o.align == 'c' then px = x - w / 2 end
  cairo_save(cr)
  if o.clip then
    local cx = o.align == 'r' and x - o.clip or (o.align == 'c' and x - o.clip / 2 or x)
    cairo_rectangle(cr, cx, y - 2, o.clip, fe.height + 4); cairo_clip(cr)
  end
  setcol(o.col or WHITE, o.a)
  cairo_move_to(cr, px, y + fe.ascent); cairo_show_text(cr, s)
  cairo_restore(cr)
  return px, w
end

local function twidth(str, o)   -- advance width of a string without drawing it
  o = o or {}
  cairo_select_font_face(cr, o.cond and FACEC or FACE, CAIRO_FONT_SLANT_NORMAL, o.bold and CAIRO_FONT_WEIGHT_BOLD or CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, (o.size or 8) * 96 / 72)
  cairo_text_extents(cr, str, te)
  return te.x_advance
end

local imgs = {}
local function image(name, x, y, w, h, o)
  o = o or {}
  local s = imgs[name]
  if not s then s = cairo_image_surface_create_from_png(IMG .. name); imgs[name] = s end
  local iw, ih = cairo_image_surface_get_width(s), cairo_image_surface_get_height(s)
  local sw, sh = o.cw or iw, o.ch or ih
  cairo_save(cr)
  cairo_translate(cr, x, y)
  cairo_rectangle(cr, 0, 0, w, h); cairo_clip(cr)
  cairo_scale(cr, w / sw, h / sh)
  local ox = -(o.cx or 0)
  if o.tint then
    setcol(o.tint, o.alpha); cairo_translate(cr, ox, 0); cairo_mask_surface(cr, s, 0, 0)
  else
    cairo_set_source_surface(cr, s, ox, 0)
    cairo_pattern_set_filter(cairo_get_source(cr), CAIRO_FILTER_BEST)
    cairo_paint_with_alpha(cr, o.alpha or 1)
  end
  cairo_restore(cr)
end

local function rrect(x, y, w, h, r)
  cairo_new_sub_path(cr)
  cairo_arc(cr, x + w - r, y + r, r, -math.pi / 2, 0)
  cairo_arc(cr, x + w - r, y + h - r, r, 0, math.pi / 2)
  cairo_arc(cr, x + r, y + h - r, r, math.pi / 2, math.pi)
  cairo_arc(cr, x + r, y + r, r, math.pi, 3 * math.pi / 2)
  cairo_close_path(cr)
end

-- StyleBackground2 (BgStyle=2): a 50 % black halo (4 px in, r 4) and a solid black body (5 px in, r 3).
local function background(w, h)
  setcol({0, 0, 0}, 0.5); rrect(4, 4, w - 8, h - 8, 4); cairo_fill(cr)
  setcol({0, 0, 0}, 1);   rrect(5, 5, w - 10, h - 10, 3); cairo_fill(cr)
end

local function bar(x, y, w, h, pct, col)
  image('BarBG.png', x, y, w, h)
  pct = math.max(0, math.min(100, pct or 0))
  if pct > 0 then setcol(col); cairo_rectangle(cr, x, y, w * pct / 100, h); cairo_fill(cr) end
  image('BarCover.png', x, y, w, h)
end

local function separator(y) setcol(INFO1, 128 / 255); cairo_rectangle(cr, 8, y, CW - 18, 1); cairo_fill(cr) end
local function grid(y, h) image('Grid.png', 8, y, CW - 18, h or 42, {alpha = 70 / 255}) end
local function arrow(up, x, y, col) image(up and 'ArrowUp.png' or 'ArrowDown.png', x, y, 12, 12, {tint = col}) end

-- history buffers, newest sample last
local function push(h, v, n) h[#h + 1] = v; if #h > 220 then table.remove(h, 1) end end
local function line(h, x, y, w, hgt, col, max)
  local n = #h; if n < 2 then return end
  local f = math.max(1, n - math.floor(w) + 1)
  setcol(col); cairo_set_line_width(cr, 1); cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND)
  for i = f, n do
    local px, py = x + w - (n - f + 1) + (i - f) + 0.5, y + hgt - 1 - math.min(1, (h[i] or 0) / max) * (hgt - 1)
    if i == f then cairo_move_to(cr, px, py) else cairo_line_to(cr, px, py) end
  end
  cairo_stroke(cr)
end
local function histogram(h, x, y, w, hgt, col, a, max)
  local n = #h; if n < 2 then return end
  local f = math.max(1, n - math.floor(w) + 1)
  setcol(col, a)
  cairo_move_to(cr, x + w - (n - f + 1), y + hgt)
  for i = f, n do cairo_line_to(cr, x + w - (n - f + 1) + (i - f), y + hgt - math.min(1, (h[i] or 0) / max) * (hgt - 1)) end
  cairo_line_to(cr, x + w - 1, y + hgt); cairo_close_path(cr); cairo_fill(cr)
end

-- ---------------------------------------------------------------- number formatting (FixedPrecisionFormat.lua)
local SUF = {' ', ' k', ' M', ' G', ' T', ' P'}
local function fmt(v, pre, base, prec)   -- prec: significant digits (4 default, totals 2, drives 5, net totals 6); pre: factor "1k"/"2k" (value already counts the first unit), base 1024 or 1000
  base = base or 1024
  local n = 1
  if pre then v = v / base; n = 2 end
  while math.abs(v) > base and n < 6 do v = v / base; n = n + 1 end
  local before = (v == 0) and 1 or math.max(1, math.floor(math.log(math.abs(v), 10)) + 1)
  return string.format('%.' .. math.max(0, (prec or 4) - before) .. 'f', v) .. SUF[n]
end
local function dhms(s)
  s = math.max(0, math.floor(s))
  return string.format('%dd %02dh %02dm %02ds', s // 86400, (s % 86400) // 3600, (s % 3600) // 60, s % 60)
end
local function num(s) return tonumber(s) or 0 end
local function parse(f) return conky_parse(f) end

-- ---------------------------------------------------------------- data sources
local function slurp(p) return RM_read_file(p) or '' end

local function meminfo()
  local s, m = slurp('/proc/meminfo'), {}
  for k, v in s:gmatch('(%w+):%s+(%d+)') do m[k] = tonumber(v) * 1024 end
  return m
end

local function mhz_avg()
  local sum, n = 0, 0
  for v in slurp('/proc/cpuinfo'):gmatch('cpu MHz%s*:%s*([%d%.]+)') do sum = sum + tonumber(v); n = n + 1 end
  return n > 0 and math.floor(sum / n + 0.5) or 0
end

local cpuname
local function cpu_name()
  if not cpuname then
    local n = slurp('/proc/cpuinfo'):match('model name%s*:%s*([^\n]+)') or 'CPU'
    n = n:gsub('%(R%)', ''):gsub('%(TM%)', ''):gsub('Intel ', ''):gsub('%d+th Gen ', ''):gsub('CPU ', ''):gsub(' @.*', ''):gsub('%s+$', '')
    cpuname = n
  end
  return cpuname
end

local fan_path
local function nct(file)   -- fan speed: CFG.fan_input, else the first hwmon chip that has fan1_input
  if not fan_path then
    if CFG.fan_input then fan_path = CFG.fan_input
    else
      local p = io.popen('ls /sys/class/hwmon/hwmon*/fan1_input 2>/dev/null | head -1')
      fan_path = (p:read('*l') or ''); p:close()
    end
  end
  return tonumber(slurp(fan_path)) or 0
end

-- block devices: busy time and throughput from /proc/diskstats
local dprev = {}
local function diskstats(dev, now)
  local rd, wr, ticks
  for line in slurp('/proc/diskstats'):gmatch('[^\n]+') do
    local f = {}
    for w in line:gmatch('%S+') do f[#f + 1] = w end
    if f[3] == dev then rd, wr, ticks = tonumber(f[6]) * 512, tonumber(f[10]) * 512, tonumber(f[13]); break end
  end
  if not rd then return 0, 0, 0 end
  local p = dprev[dev]; dprev[dev] = {rd, wr, ticks, now}
  if not p then return 0, 0, 0 end
  local dt = math.max(0.2, now - p[4])
  return (rd - p[1]) / dt, (wr - p[2]) / dt, math.min(100, math.max(0, (ticks - p[3]) / (dt * 10)))
end

-- ---------------------------------------------------------------- panel frame
local function frame(name, S, tick, draw)
  if conky_window == nil then return end
  local pw, ph = conky_window.width, conky_window.height
  local W, H = pw / S, ph / S
  CW, CH = W, H
  tick()
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable, conky_window.visual, pw, ph)
  cr = cairo_create(cs)
  local function run()
    cairo_set_operator(cr, CAIRO_OPERATOR_CLEAR); cairo_paint(cr); cairo_set_operator(cr, CAIRO_OPERATOR_OVER)
    local fo = cairo_font_options_create()
    cairo_font_options_set_antialias(fo, CAIRO_ANTIALIAS_GRAY)
    cairo_font_options_set_hint_style(fo, CAIRO_HINT_STYLE_NONE)
    cairo_font_options_set_hint_metrics(fo, CAIRO_HINT_METRICS_OFF)
    cairo_set_font_options(cr, fo); cairo_font_options_destroy(fo)
    cairo_set_antialias(cr, CAIRO_ANTIALIAS_BEST)
    cairo_scale(cr, S, S)
    background(W, H)
    draw()
  end
  run()
  cairo_destroy(cr); cairo_surface_destroy(cs)
  local dump = os.getenv('RM_PNG')
  if dump then   -- test render to a PNG with real alpha (used with Xvfb)
    local is = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, pw, ph)
    cr = cairo_create(is); run(); cairo_destroy(cr)
    cairo_surface_write_to_png(is, dump .. '/' .. name .. '.png'); cairo_surface_destroy(is)
  end
end

-- ================================================================ CPU  (All CPU Meter; skin Scale 1.72, width/height follow the window)
-- Enhancements over the stock skin: wider (BgWidth), taller, rows 12 -> 12.5 with 8.5 pt text, double gap under the logo block.
local NC = 0
for _ in slurp('/proc/cpuinfo'):gmatch('processor%s*:') do NC = NC + 1 end
NC = math.max(NC, 1)
local cpu = {hist = {}, ram = {}, page = {}, v = {}}
for i = 1, NC do cpu.hist[i] = {} end
local function cpu_tick()
  local m = meminfo()
  cpu.total = num(parse('${cpu cpu0}'))
  for i = 1, NC do cpu.v[i] = num(parse('${cpu cpu' .. i .. '}')); push(cpu.hist[i], cpu.v[i]) end
  cpu.mhz = mhz_avg()
  cpu.ramt, cpu.rama = m.MemTotal or 1, m.MemAvailable or 0
  cpu.ramu = cpu.ramt - cpu.rama
  cpu.swt, cpu.swf = m.SwapTotal or 0, m.SwapFree or 0
  cpu.swu = cpu.swt - cpu.swf
  push(cpu.ram, cpu.ramu * 100 / cpu.ramt)
  push(cpu.page, cpu.swt > 0 and cpu.swu * 100 / cpu.swt or 0)
  -- HWiNFO-style fan usage: the highest RPM ever seen counts as 100 % (kept across restarts)
  cpu.fanrpm = nct()
  if not cpu.fanmax then cpu.fanmax = tonumber(slurp(CACHE .. '/fanmax')) or 0 end
  if cpu.fanrpm > cpu.fanmax then
    cpu.fanmax = cpu.fanrpm
    local f = io.open(CACHE .. '/fanmax', 'w'); if f then f:write(string.format('%d', cpu.fanmax)); f:close() end
  end
  cpu.fanpct = cpu.fanmax > 0 and cpu.fanrpm * 100 / cpu.fanmax or 0
end
local function cpu_draw()
  local P, R, bw, fs = 12.5, CW - 12, CW - 96, 8.5
  local function T(x, y, s, o) o = o or {}; o.size = o.size or fs; return text(x, y, s, o) end
  image('CPU_intel_generic.png', 9, 9, 35, 35)
  T(math.max(CW / 2, 80), 5, 'CPU Meter', {size = 9.5, bold = true, align = 'c'})
  T(R, 5, string.format('%d%%', cpu.total), {size = 9.5, bold = true, align = 'r'})
  T(R, 20, string.format('[%s°C]', conky_coreavgtemp()), {col = SUB2, align = 'r'})
  T(50, 20, cpu_name(), {col = SUB, clip = CW - 57})
  T(50, 20 + P, string.format('Clock:  %d MHz', cpu.mhz), {col = SUB2})
  local yl = 20 + 2 * P + 5                       -- Used/Free/Total (gap under the logo block doubled)
  T(19, yl, 'Used'); T(CW / 2 + 6, yl, 'Free', {align = 'c'}); T(CW - 14, yl, 'Total', {align = 'r'})
  local yr, yp = yl + P, yl + 2 * P
  T(10, yr, fmt(cpu.ramu) .. 'B', {col = INFO1}); T(CW / 2 + 6, yr, fmt(cpu.rama) .. 'B', {col = INFO1, align = 'c'}); T(R, yr, fmt(cpu.ramt, false, 1024, 2) .. 'B', {col = INFO1, align = 'r'})
  T(10, yp, fmt(cpu.swu) .. 'B', {col = PAGE}); T(CW / 2 + 6, yp, fmt(cpu.swf) .. 'B', {col = PAGE, align = 'c'}); T(R, yp, fmt(cpu.swt, false, 1024, 2) .. 'B', {col = PAGE, align = 'r'})
  local mx = R - twidth('100%', {cond = true, size = fs}) - 6 - twidth('Page', {cond = true, size = fs})   -- RAM/Page label column
  local function row(y, label, pct, col)
    bar(10, y, mx - 4 - 10, 7, pct, col)
    T(mx, y - 5, label, {col = col, cond = true})
    T(R, y - 5, string.format('%d%%', math.floor(pct + 0.5)), {col = col, cond = true, align = 'r'})
  end
  local yb = yp + 19
  row(yb, 'RAM', cpu.ramu * 100 / cpu.ramt, INFO1)
  row(yb + P, 'Page', cpu.swt > 0 and cpu.swu * 100 / cpu.swt or 0, PAGE)
  local yf = yb + 2 * P
  bar(10, yf, bw, 7, cpu.fanpct, INFO2)
  image('Fan.png', CW - 82, yf - 2, 10, 10, {tint = INFO2})
  T(CW - 70, yf - 5, string.format('[%d]', cpu.fanrpm), {col = INFO2, cond = true})
  T(R, yf - 5, string.format('%d%%', math.floor(cpu.fanpct + 0.5)), {col = INFO2, cond = true, align = 'r'})
  local y1 = yf + P
  for i = 1, NC do
    local y = y1 + P * (i - 1)
    bar(10, y, bw, 7, cpu.v[i], pal(i))
    T(CW - 82, y - 5, string.format('%02d [%s°C]', i, conky_coretemp(i)), {col = pal(i), cond = true})
    T(R, y - 5, string.format('%d%%', math.floor(cpu.v[i] + 0.5)), {col = pal(i), cond = true, align = 'r'})
  end
  local gy = y1 + P * (NC - 1) - 5 + 18
  local gh = CH - 10 - gy
  grid(gy, gh)
  local gw = CW - 19
  for i = NC, 1, -1 do line(cpu.hist[i], 9, gy + 1, gw, gh - 2, pal(i), 100) end
  line(cpu.page, 9, gy + 1, gw, gh - 2, PAGE, 100)
  line(cpu.ram, 9, gy + 1, gw, gh - 2, INFO1, 100)
end
function conky_draw_cpu() frame('cpu', 1.72, cpu_tick, cpu_draw) end

-- ================================================================ GPU  (GPU Meter; skin Scale 1.95)
local gpu = {vram = {}, util = {}, temp = {}, fan = {}}
local function gpu_tick()
  local g = function(k) return conky_gpu(k .. '_raw') end
  gpu.name = conky_gpu('name'):gsub('GeForce ', '')
  gpu.clk, gpu.memclk, gpu.power = math.floor(g('clk') + 0.5), math.floor(g('memclk') + 0.5), g('power')
  gpu.used, gpu.free, gpu.total = g('used') * 1048576, g('free') * 1048576, g('total') * 1048576
  gpu.temp_v, gpu.util_v, gpu.fan_v = math.floor(g('temp') + 0.5), math.floor(g('util') + 0.5), math.floor(g('fan') + 0.5)
  gpu.vp = gpu.total > 0 and gpu.used * 100 / gpu.total or 0
  push(gpu.vram, gpu.vp); push(gpu.util, gpu.util_v); push(gpu.temp, gpu.temp_v); push(gpu.fan, gpu.fan_v)
end
local function gpu_draw()
  local g, R = 4.8, CW - 12   -- g: gap under the logo block (doubled, then cut by 20 %)
  local lx = R - twidth('100%', {cond = true}) - 6 - twidth('Usage', {cond = true})   -- label column, next to the percentages
  local bw = lx - 4 - 10                                                              -- bars run up to the labels
  image('GPU_nvidia.png', 9, 9, 35, 35)
  text(math.max(CW / 2, 81), 5, 'GPU Meter', {size = 9, bold = true, align = 'c'})
  text(50, 20, gpu.name, {col = SUB, clip = CW - 57})
  text(50, 32, string.format('Clock:  %d MHz', gpu.clk), {col = SUB2})
  text(19, 44 + g, 'Used'); text(CW / 2 + 6, 44 + g, 'Free', {align = 'c'}); text(CW - 14, 44 + g, 'Total', {align = 'r'})
  text(10, 56 + g, fmt(gpu.used) .. 'B', {col = INFO1}); text(CW / 2 + 6, 56 + g, fmt(gpu.free) .. 'B', {col = INFO1, align = 'c'}); text(R, 56 + g, fmt(gpu.total, false, 1024, 2) .. 'B', {col = INFO1, align = 'r'})
  bar(10, 73 + g, bw, 7, gpu.vp, INFO1)
  text(lx, 68 + g, 'VRAM', {col = INFO1, cond = true}); text(R, 68 + g, string.format('%d%%', math.floor(gpu.vp + 0.5)), {col = INFO1, cond = true, align = 'r'})
  text(10, 80 + g, 'Memory Clock:', {col = INFO2}); text(R, 80 + g, string.format('%d MHz', gpu.memclk), {col = INFO2, align = 'r'})
  separator(96 + g)
  text(10, 96 + g, 'GPU Temperature:', {col = GPU_PAL[1]}); text(R, 96 + g, string.format('%d °C', gpu.temp_v), {col = GPU_PAL[1], align = 'r'})
  bar(10, 113 + g, bw, 7, gpu.util_v, GPU_PAL[2])
  text(lx, 108 + g, 'GPU', {col = GPU_PAL[2], cond = true}); text(R, 108 + g, string.format('%d%%', gpu.util_v), {col = GPU_PAL[2], cond = true, align = 'r'})
  for f = 1, 2 do   -- two fans on one duty value; nvidia-smi reports no RPM on Linux
    local y = 124 + g + (f - 1) * 28
    separator(y)
    text(10, y, f == 1 and 'Fan Speed:' or 'Fan 2 Speed:', {col = GPU_PAL[f + 2]})
    text(R, y, string.format('%d %%', gpu.fan_v), {col = GPU_PAL[f + 2], align = 'r'})
    bar(10, y + 17, bw, 7, gpu.fan_v, GPU_PAL[f + 2])
    text(lx, y + 12, 'Usage', {col = GPU_PAL[f + 2], cond = true}); text(R, y + 12, string.format('%d%%', gpu.fan_v), {col = GPU_PAL[f + 2], cond = true, align = 'r'})
  end
  separator(180 + g)   -- option 1 (Windows: core voltage; Linux has none, so board power draw)
  text(10, 180 + g, 'Power:', {col = GPU_PAL[4]}); text(R, 180 + g, string.format('%.0f W', gpu.power), {col = GPU_PAL[4], align = 'r'})
  local gy = 198 + g
  local gh = CH - 10 - gy
  grid(gy, gh)
  local gw = CW - 19
  line(gpu.fan, 9, gy + 1, gw, gh - 2, GPU_PAL[4], 100); line(gpu.fan, 9, gy + 1, gw, gh - 2, GPU_PAL[3], 100)
  line(gpu.vram, 9, gy + 1, gw, gh - 2, INFO1, 100); line(gpu.util, 9, gy + 1, gw, gh - 2, GPU_PAL[2], 100); line(gpu.temp, 9, gy + 1, gw, gh - 2, GPU_PAL[1], 100)
end
function conky_draw_gpu() frame('gpu', 1.95, gpu_tick, gpu_draw) end

-- ================================================================ Network (Network Meter Pro; skin Scale 1.95)
local IF = CFG.net_iface
if not IF then   -- default-route interface
  local p = io.popen("ip route show default 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i==\"dev\"){print $(i+1); exit}}'")
  IF = (p:read('*l') or ''):gsub('%s', ''); p:close()
  if IF == '' then IF = 'eth0' end
end
local net = {dn = {}, up = {}, peak = 0}
local NETSTATE = CACHE .. '/nettotal'
local function net_load()
  local s = slurp(NETSTATE)
  local rx, tx, prx, ptx, peak = s:match('(%d+) (%d+) (%d+) (%d+) (%d+)')
  net.tot_rx, net.tot_tx, net.last_rx, net.last_tx, net.peak = tonumber(rx) or 0, tonumber(tx) or 0, tonumber(prx) or 0, tonumber(ptx) or 0, tonumber(peak) or 0
end
local net_saved = 0
local function net_tick()
  if not net.tot_rx then net_load() end
  net.rx, net.tx = num(slurp('/sys/class/net/' .. IF .. '/statistics/rx_bytes')), num(slurp('/sys/class/net/' .. IF .. '/statistics/tx_bytes'))
  net.tot_rx = net.tot_rx + (net.rx >= net.last_rx and net.rx - net.last_rx or net.rx); net.last_rx = net.rx
  net.tot_tx = net.tot_tx + (net.tx >= net.last_tx and net.tx - net.last_tx or net.tx); net.last_tx = net.tx
  net.d = num(parse('${downspeedf ' .. IF .. '}')) * 1024
  net.u = num(parse('${upspeedf ' .. IF .. '}')) * 1024
  net.peak = math.max(net.peak, net.d * 8, net.u * 8)
  push(net.dn, net.d); push(net.up, net.u)
  if os.time() - net_saved >= 30 then
    net_saved = os.time()
    local f = io.open(NETSTATE, 'w')
    if f then f:write(string.format('%.0f %.0f %.0f %.0f %.0f', net.tot_rx, net.tot_tx, net.last_rx, net.last_tx, net.peak)); f:close() end
  end
  net.ip = parse('${addr ' .. IF .. '}')
  net.ext = conky_extip()
  net.ping = conky_ping()
  net.online = net.ping ~= '-- ms'
end
local function maxof(h) local m = 1; for _, v in ipairs(h) do if v > m then m = v end end; return m end
local function net_draw()
  local x2, x3 = CW - 79, CW - 67
  local frame_i = (net.d > 1 and net.u > 1) and 4 or (net.d > 1 and 2 or (net.u > 1 and 3 or 1))
  image('Network.png', 8, 7, 30, 30, {cx = 72 * frame_i, cw = 72, ch = 72})
  image('NetworkInternet.png', CW - 24, 8, 13, 13, {cx = net.online and 32 or 0, cw = 32, ch = 32})
  text(math.max(CW / 2, 87), 5, 'Network Meter', {size = 9, bold = true, align = 'c'})
  text(43, 20, 'Peak: ' .. fmt(net.peak, false, 1000) .. 'bit/s', {col = SUB})
  local _, iw = text(10, 40, 'Int IP:', {col = INFO1}); local vx = 10 + iw + 6
  text(vx, 40, net.ip, {col = INFO1, clip = CW - vx - 24}); text(10, 51, 'Ext IP:', {col = INFO1}); text(vx, 51, net.ext, {col = INFO1, clip = CW - vx - 24})
  image('RefreshUp.png', CW - 23, 53, 12, 12, {tint = INFO1})
  text(10, 65, 'Ping:  ' .. net.ping, {col = INFO2}); image('NetworkSpeed.png', CW - 23, 67, 12, 12, {tint = INFO2})
  text(10, 77, 'Ethernet', {col = PAL[3], clip = CW - 18})
  text(10, 89, 'Intel Ethernet Controller I225-V', {col = PAL[3], clip = CW - 18})
  arrow(true, 8, 105, PAL[1]); arrow(true, x2, 105, PAL[1])
  text(22, 103, fmt(net.u * 8, false, 1000) .. 'bit/s', {col = PAL[1], cond = true}); text(x2 + 14, 103, fmt(net.u) .. 'B/s', {col = PAL[1], cond = true})
  arrow(false, 8, 117, PAL[2]); arrow(false, x2, 117, PAL[2])
  text(22, 115, fmt(net.d * 8, false, 1000) .. 'bit/s', {col = PAL[2], cond = true}); text(x2 + 14, 115, fmt(net.d) .. 'B/s', {col = PAL[2], cond = true})
  local gy, ys = 134, CH - 48            -- graph takes the extra height; the stats block sits at the bottom
  grid(gy, ys - gy)
  local m, gw = math.max(maxof(net.dn), maxof(net.up)), CW - 19
  line(net.up, 9, gy + 1, gw, ys - gy - 2, PAL[1], m); line(net.dn, 9, gy + 1, gw, ys - gy - 2, PAL[2], m)
  local _, cw1 = text(22, ys, 'Current', {col = INFO1}); image('RefreshUp.png', 22 + cw1 + 4, ys + 2, 12, 12, {tint = INFO1})
  local _, cw2 = text(x3 + 2, ys, 'Total', {col = INFO1}); image('RefreshUp.png', x3 + 2 + cw2 + 4, ys + 2, 12, 12, {tint = INFO1})
  arrow(true, 8, ys + 14, PAL[1]); arrow(true, CW - 81, ys + 14, PAL[1])
  text(22, ys + 12, fmt(net.tx, false, 1024, 6) .. 'B', {col = PAL[1], cond = true}); text(x3 + 2, ys + 12, fmt(net.tot_tx, false, 1024, 6) .. 'B', {col = PAL[1], cond = true})
  arrow(false, 8, ys + 28, PAL[2]); arrow(false, CW - 81, ys + 28, PAL[2])
  text(22, ys + 26, fmt(net.rx, false, 1024, 6) .. 'B', {col = PAL[2], cond = true}); text(x3 + 2, ys + 26, fmt(net.tot_rx, false, 1024, 6) .. 'B', {col = PAL[2], cond = true})
end
function conky_draw_network() frame('network', 1.95, net_tick, net_draw) end

-- ================================================================ Drives (Drives Meter; skin Scale 1.9)
-- CFG.drives = {{label, mountpoint}, ...} (up to ~6); default: auto-detected mounted disk filesystems.
local DRIVES = {}
local function build_drives()
  local list = CFG.drives
  if not list then
    list = {}
    local seen = {}
    local p = io.popen("df --output=source,target -x tmpfs -x devtmpfs -x squashfs -x efivarfs -x overlay -x fuse.portal 2>/dev/null | tail -n +2")
    for line in p:lines() do
      local src, tgt = line:match('^(%S+)%s+(.+)$')
      if src and src:match('^/dev/') and not seen[src] and not tgt:match('^/boot') and not tgt:match('^/efi') and #list < 6 then
        seen[src] = true; list[#list + 1] = {tgt == '/' and '/ (root)' or tgt, tgt}
      end
    end
    p:close()
  end
  for _, d in ipairs(list) do DRIVES[#DRIVES + 1] = {d[1], nil, d[2]} end
end
local drv = {hist = {}, busy = {}}
local drv_dev = false
local function resolve_devs()
  drv_dev = true
  build_drives()
  for _, d in ipairs(DRIVES) do
    if d[3] then
      local p = io.popen('lsblk -no PKNAME "$(findmnt -no SOURCE ' .. d[3] .. ')" 2>/dev/null | head -1')
      d[2] = (p:read('*l') or ''):gsub('%s', ''); p:close()
      if d[2] == '' then d[2] = nil end
    end
  end
end
local function drives_tick()
  if not drv_dev then resolve_devs() end
  local now = tonumber(slurp('/proc/uptime'):match('^(%S+)')) or os.time()
  local df = RM_refresh('df', 10, "df -B1 --output=target,size,used,avail 2>/dev/null | tail -n +2")
  local tab = {}
  for t, sz, us, av in df:gmatch('([^\n]-)%s+(%d+)%s+(%d+)%s+(%d+)\n') do tab[t] = {tonumber(sz), tonumber(sz) - tonumber(av), tonumber(av)} end
  local tot = 0
  for i, d in ipairs(DRIVES) do
    local r, w, busy = 0, 0, 0
    if d[2] then r, w, busy = diskstats(d[2], now) end
    d.r, d.w, d.busy = r, w, busy
    d.fs = d[3] and tab[d[3]] or nil
    if not d.fs and d[4] then
      local sz = tonumber(slurp('/sys/class/block/' .. d[4] .. '/size')); if sz then d.fs = {sz * 512, nil, nil} end
    end
    drv.hist[i] = drv.hist[i] or {}; drv.busy[i] = drv.busy[i] or {}
    push(drv.busy[i], busy); push(drv.hist[i], r + w)
    tot = math.max(tot, busy)
  end
  drv.top = tot
end
local function drives_draw()
  local R = CW - 12
  local pp = (CH - 80) / #DRIVES            -- block pitch (stock 50): the spare height becomes row spacing
  local k = pp / 50
  image('Drive.png', 8, 8, 17, 17)
  text(CW >= 172 and CW / 2 or 74, 5, 'Drives Meter', {size = 9, bold = true, align = 'c'})
  text(R, 5, string.format('%d%%', math.floor(drv.top + 0.5)), {size = 9, bold = true, align = 'r'})
  for i, d in ipairs(DRIVES) do
    local b, col = 26 + (i - 1) * pp, DRV_PAL[i]
    if i > 1 then separator(b) end
    text(10, b, d[1], {col = col, clip = CW - 45})
    text(R, b, string.format('%d%%', math.floor(d.busy + 0.5)), {col = col, align = 'r'})
    local fs = d.fs
    local pct = (fs and fs[2]) and fs[2] / fs[1] or 0
    text(10, b + 14 * k, 'Used: ' .. ((fs and fs[2]) and fmt(fs[2], false, 1024, 5) .. 'B' or '--'), {col = INFO1, cond = true, size = 7})
    text(R, b + 14 * k, 'Free: ' .. ((fs and fs[3]) and fmt(fs[3], false, 1024, 5) .. 'B' or '--'), {col = INFO1, cond = true, size = 7, align = 'r'})
    text(10, b + 24 * k, 'Total: ' .. (fs and fmt(fs[1], false, 1024, 5) .. 'B' or '--'), {col = INFO1, cond = true, size = 7})
    local bc = pct >= 0.90 and c(200, 0, 0) or (pct >= 0.80 and c(220, 200, 0) or INFO1)
    bar(84, b + 27 * k, CW - 96, 7, pct * 100, bc)
    arrow(true, 8, b + 36 * k, col); text(22, b + 34 * k, fmt(d.r, true) .. 'B/s', {col = col, cond = true})
    arrow(false, CW - 82, b + 36 * k, col); text(CW - 68, b + 34 * k, fmt(d.w, true) .. 'B/s', {col = col, cond = true})
  end
  local gy = 28 + #DRIVES * pp
  local gh = CH - 10 - gy
  grid(gy, gh)
  local gw = CW - 19
  for i = #DRIVES, 1, -1 do histogram(drv.busy[i], 9, gy + 1, gw, gh - 2, DRV_PAL[i], 50 / 255, 100) end
  for i = #DRIVES, 1, -1 do line(drv.hist[i], 9, gy + 1, gw, gh - 2, DRV_PAL[i], math.max(1, maxof(drv.hist[i]))) end
end
function conky_draw_drives() frame('drives', 1.9, drives_tick, drives_draw) end

-- ================================================================ Weather (Weather Meter, collapsed; skin Scale 1.95)
local function wx_icon()
  local code, day = tonumber(conky_weather('code')) or -1, tonumber(conky_weather('is_day')) == 1
  local map = {[0] = {32, 31}, [1] = {34, 33}, [2] = {30, 29}, [3] = {26, 26}, [45] = {20, 20}, [48] = {20, 20}, [51] = {9, 9}, [53] = {9, 9},
    [55] = {9, 9}, [61] = {11, 11}, [63] = {12, 12}, [65] = {40, 40}, [71] = {14, 14}, [73] = {16, 16}, [75] = {41, 46}, [80] = {39, 45},
    [81] = {39, 45}, [82] = {40, 40}, [95] = {4, 4}, [96] = {4, 4}, [99] = {4, 4}}
  local m = map[code] or {26, 26}
  return 'wx/' .. (day and m[1] or m[2]) .. '.png'
end
local wx = {}
local function wx_tick()
  wx.temp, wx.hi, wx.lo, wx.feels, wx.cond = conky_weather('temp'), conky_weather('hi'), conky_weather('lo'), conky_weather('feels'), conky_weather('cond')
  wx.icon, wx.upd = wx_icon(), conky_weather('updated')
end
local function wx_draw()
  local R = CW - 12
  image(wx.icon, 8, 20, 60, 60)
  text(CW >= 168 and CW / 2 or 76, 5, 'Weather Meter', {size = 9, bold = true, align = 'c'})
  image('RefreshUp.png', CW - 38, 7, 14, 14, {tint = INFO1})
  text(R, 20, wx.temp, {size = 18, bold = true, col = SUB, align = 'r'})
  text(R, 51, string.format('Hi: %s  Lo: %s', wx.hi, wx.lo), {col = INFO1, align = 'r'})
  text(R, 64, 'Feels Like: ' .. wx.feels, {col = INFO1, align = 'r'})
  text(R, 79, wx.cond, {col = SUB2, align = 'r', clip = CW - 18})
  text(R, 92, CFG.place or '', {col = PAL[1], align = 'r', clip = CW - 18})
  separator(CH - 21)
  local y, mo, d, hh, mi = wx.upd:match('(%d+)-(%d+)-(%d+) (%d+):(%d+)')
  text(10, CH - 21, y and string.format('Updated:  %s-%s-%s %s:%s', d, mo, y:sub(3), hh, mi) or 'Updated:  --', {col = INFO1, size = 7, cond = true, clip = CW - 18})
end
function conky_draw_weather() frame('weather', 1.95, wx_tick, wx_draw) end

-- ================================================================ Chronometer (digital; skin Scale 1.95, same height as Weather)
local ck = {}
local function ck_tick()
  ck.time = os.date('%I:%M'):gsub('^0', '')
  ck.sec, ck.ampm = os.date('%S'), os.date('%p'):upper()
  ck.date = os.date('%A, %d %b, %Y'):gsub('(, )0', '%1')
  ck.day, ck.week, ck.q = os.date('%j'):gsub('^0+', ''), os.date('%V'):gsub('^0', ''), conky_quarter()
end
local function ck_draw()
  local R = CW - 12
  local tx = (#ck.time == 4) and CW / 2 or CW / 2 + 7
  local x1, w1 = text(tx, 3, ck.time, {size = 18, bold = true, col = INFO1, align = 'r'})
  local x2, w2 = text(tx + 1, 9, ck.sec, {size = 14, bold = true, col = INFO1})
  text(tx + 1 + w2 + 2, 9, ck.ampm, {size = 10, bold = true, col = INFO1})
  text(CW / 2 - 1, 30, ck.date, {col = SUB, align = 'c', clip = CW - 18})
  local dx, dw = text(10, 46, 'Day: ' .. ck.day, {col = SUB2, size = 7, cond = true})
  text(10 + dw + 13, 46, 'Week: ' .. ck.week, {col = SUB2, size = 7, cond = true})
  text(R, 46, 'Quarter: ' .. ck.q, {col = SUB2, size = 7, cond = true, align = 'r'})
  separator(61)
  text(10, 63, 'Uptime:', {col = INFO2}); text(R, 63, conky_uptime(), {col = INFO2, align = 'r'})
  text(10, 76, 'Logon:', {col = INFO2}); text(R, 76, conky_logon(), {col = INFO2, align = 'r'})
  separator(92)
  text(10, 94, 'Time to New Year ' .. conky_nextyear() .. ':', {col = INFO1, clip = CW - 18})
  text(10, 107, conky_newyear(), {col = INFO1})
end
function conky_draw_clock() frame('clock', 1.95, ck_tick, ck_draw) end

-- ================================================================ Double-click actions (like the Windows gadgets: double-click the logo)
-- Override in config.lua: actions = {cpu = '...', gpu = '...', network = '...', drives = '...'} (shell command; '' disables).
local ACTIONS = {
  cpu     = 'plasma-systemmonitor --page-name Processes',   -- Task Manager equivalent
  gpu     = 'nvidia-settings',                              -- NVIDIA control panel
  network = 'systemsettings kcm_networkmanagement',         -- network connections
  drives  = 'dolphin',                                      -- file manager ("This PC")
}
do
  local user = (type(CFG) == 'table' and type(CFG.actions) == 'table') and CFG.actions or {}
  for k, v in pairs(user) do ACTIONS[k] = v end
end
-- logo hit boxes in skin units {x, y, w, h} and the panel Scale
local HIT = {cpu = {9, 9, 35, 35, 1.72}, gpu = {9, 9, 35, 35, 1.95}, network = {8, 7, 30, 30, 1.95}, drives = {8, 8, 17, 17, 1.9}}
local last_click = {}
local function launch(cmd)
  local q = "'" .. cmd:gsub("'", "'\\''") .. "'"
  -- systemd-run puts the app in its own scope, so restarting the gadgets does not kill it
  os.execute('(systemd-run --user --collect --quiet sh -c ' .. q .. ' || setsid -f sh -c ' .. q .. ') >/dev/null 2>&1 &')
end
local function mouse(name, ev)
  if ev.type ~= 'button_down' or (ev.button ~= 'left' and ev.button ~= 1) then return false end
  local h = HIT[name]
  local x, y = ev.x / h[5], ev.y / h[5]
  if x < h[1] - 3 or x > h[1] + h[3] + 3 or y < h[2] - 3 or y > h[2] + h[4] + 3 then last_click[name] = nil; return false end
  local t = tonumber(ev.time) or (os.time() * 1000)
  if last_click[name] and t - last_click[name] <= 500 then
    last_click[name] = nil
    if ACTIONS[name] and ACTIONS[name] ~= '' then launch(ACTIONS[name]) end
  else
    last_click[name] = t
  end
  return true
end
function conky_mouse_cpu(ev) return mouse('cpu', ev) end
function conky_mouse_gpu(ev) return mouse('gpu', ev) end
function conky_mouse_network(ev) return mouse('network', ev) end
function conky_mouse_drives(ev) return mouse('drives', ev) end
