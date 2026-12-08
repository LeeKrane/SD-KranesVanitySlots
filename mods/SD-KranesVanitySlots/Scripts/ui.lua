local Ui = {}

local function srgb(hex, a)
  local function ch(i)
    local c = tonumber(hex:sub(i, i + 1), 16) / 255
    return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
  end
  return { R = ch(1), G = ch(3), B = ch(5), A = a or 1 }
end
Ui.srgb = srgb

Ui.C = {
  night = srgb("0F1517", 0.94),
  surface = srgb("182022"),
  btn = srgb("222C2F"),
  btn_hover = srgb("2E3B3F"),
  ghost_hover = srgb("1C2527"),
  line = srgb("263033"),
  ring = srgb("45514F"),
  bone = srgb("E4E6E0"),
  dim = srgb("8C968F"),
  amber = srgb("DB751A"),
  ok = srgb("7DC46A"),
  warn = srgb("E5BF57"),
  sel_fill = srgb("2A2219"),
  preview = srgb("1E2A33"),
  row = srgb("222C2F", 0.35),
  pill_ok = srgb("7DC46A", 0.14),
  pill_warn = srgb("E5BF57", 0.14),
  pill_hid = srgb("8C968F", 0.22),
  ring2 = srgb("36413F"),
  off = srgb("56605D"),
  danger = srgb("9E3B2F"),
  danger_hover = srgb("B8473A"),
  modal_veil = { R = 0, G = 0, B = 0, A = 0.62 },
  clear = { R = 0, G = 0, B = 0, A = 0 },
  white = { R = 1, G = 1, B = 1, A = 1 },
}
local C = Ui.C

local ROUNDED_BOX, FIXED_RADIUS, HALF_HEIGHT = 4, 0, 1
local VALIGN_CENTER, ALIGN_FILL, SIZE_FILL = 2, 0, 1
Ui.VALIGN_CENTER, Ui.ALIGN_FILL = VALIGN_CENTER, ALIGN_FILL

Ui.tree, Ui.serial = nil, 0

function Ui.new(short)
  Ui.serial = Ui.serial + 1
  local o = StaticConstructObject(StaticFindObject("/Script/UMG." .. short), Ui.tree, FName("kvs_" .. short .. Ui.serial))
  if not (o and o:IsValid()) then error("cannot construct " .. short, 0) end
  return o
end
local new = Ui.new

function Ui.margin(l, t, r, b) return { Left = l or 0, Top = t or 0, Right = r or 0, Bottom = b or 0 } end
local margin = Ui.margin

function Ui.set_color(tb, color)
  pcall(function() tb:SetColorAndOpacity({ SpecifiedColor = color, ColorUseRule = 0 }) end)
end

local FONT = "/Engine/EngineFonts/Roboto.Roboto"

function Ui.set_font(tb, size, bold)
  pcall(function()
    local font = StaticFindObject(FONT)
    if not (font and font:IsValid()) then return end
    tb:SetFont({ FontObject = font, TypefaceFontName = FName(bold and "Bold" or "Regular"), Size = size })
  end)
end

function Ui.text(s, size, color, bold)
  local t = new("TextBlock")
  pcall(function() t:SetText(FText(s or "")) end)
  Ui.set_font(t, size or 14, bold)
  Ui.set_color(t, color or C.bone)
  return t
end

function Ui.set_text(t, s) pcall(function() t:SetText(FText(s or "")) end) end

function Ui.sized(w, width, height)
  local sb = new("SizeBox")
  if width then pcall(function() sb:SetWidthOverride(width) end) end
  if height then pcall(function() sb:SetHeightOverride(height) end) end
  if w then sb:SetContent(w) end
  return sb
end

function Ui.vadd(vb, w, top, bottom, fill)
  local slot = vb:AddChildToVerticalBox(w)
  pcall(function() slot:SetPadding(margin(0, top, 0, bottom)) end)
  if fill then pcall(function() slot:SetSize({ Value = 1.0, SizeRule = SIZE_FILL }) end) end
  return slot
end

function Ui.hadd(hb, w, fill, left, valign)
  local slot = hb:AddChildToHorizontalBox(w)
  pcall(function() slot:SetVerticalAlignment(valign or VALIGN_CENTER) end)
  if fill then pcall(function() slot:SetSize({ Value = 1.0, SizeRule = SIZE_FILL }) end) end
  if left then pcall(function() slot:SetPadding(margin(left, 0, 0, 0)) end) end
  return slot
end

function Ui.brush(fill, radius, outline)
  local r = radius or 0
  return { TintColor = { SpecifiedColor = fill or C.clear, ColorUseRule = 0 }, DrawAs = ROUNDED_BOX,
    OutlineSettings = { CornerRadii = { X = r, Y = r, Z = r, W = r }, RoundingType = radius and FIXED_RADIUS or HALF_HEIGHT,
      Width = outline and 2 or 0, Color = { SpecifiedColor = outline or C.clear, ColorUseRule = 0 } } }
end

function Ui.paint(bd, fill, radius, outline)
  pcall(function() bd:SetBrush(Ui.brush(fill, radius, outline)) end)
end

function Ui.box(content, color, radius, l, t, r, b, outline)
  local bd = new("Border")
  Ui.paint(bd, color, radius, outline)
  pcall(function() bd:SetPadding(margin(l, t, r, b)) end)
  if content then bd:SetContent(content) end
  return bd
end

function Ui.dot(color, size)
  local d = Ui.box(nil, color, nil)
  return d, Ui.sized(d, size, size)
end

function Ui.clickable(content, radius)
  local bg = Ui.box(nil, C.btn, radius)
  local b = new("Button")
  pcall(function() b:SetBackgroundColor(C.clear) end)
  pcall(function() b.IsFocusable = false end)
  local s = b:SetContent(content)
  pcall(function() s:SetHorizontalAlignment(ALIGN_FILL) end)
  pcall(function() s:SetVerticalAlignment(ALIGN_FILL) end)
  pcall(function() s:SetPadding(margin()) end)
  bg:SetContent(b)
  return bg, b
end


return Ui