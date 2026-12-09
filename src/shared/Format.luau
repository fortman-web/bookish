--!strict
-- Number and time formatting shared by server and client.
-- Rounds to 3 significant digits BEFORE picking the suffix, so 999,999 shows
-- "1M" and never "1000K". Past the suffix list it falls back to "1.23e45".

local Format = {}

local SUFFIXES = {
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
	"UDc", "DDc", "TDc", "QaDc", "QiDc", "SxDc", "SpDc", "OcDc", "NoDc", "Vg",
}

local function trim(s: string): string
	-- "1.50" -> "1.5", "2.00" -> "2"
	if string.find(s, "%.") then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	return s
end

function Format.Number(n: number): string
	if n ~= n then
		return "0"
	end
	if n == math.huge then
		return "inf"
	end
	local sign = if n < 0 then "-" else ""
	n = math.abs(n)
	if n < 1000 then
		if n < 10 and n ~= math.floor(n) then
			return sign .. trim(string.format("%.2f", n))
		end
		return sign .. tostring(math.floor(n + 0.5))
	end
	local exponent = math.floor(math.log10(n))
	-- Round to 3 significant digits first.
	local scale = 10 ^ (exponent - 2)
	local rounded = math.floor(n / scale + 0.5) * scale
	exponent = math.floor(math.log10(rounded) + 1e-9)
	local group = math.floor(exponent / 3)
	if group + 1 > #SUFFIXES then
		local mantissa = rounded / 10 ^ exponent
		return sign .. trim(string.format("%.2f", mantissa)) .. "e" .. exponent
	end
	local value = rounded / 10 ^ (group * 3)
	local text: string
	if value >= 100 then
		text = string.format("%.0f", value)
	elseif value >= 10 then
		text = trim(string.format("%.1f", value))
	else
		text = trim(string.format("%.2f", value))
	end
	return sign .. text .. SUFFIXES[group + 1]
end

-- Multipliers: "x1.5", "x2.4K"
function Format.Multiplier(n: number): string
	return "x" .. Format.Number(n)
end

-- Bonus fraction 0.8 -> "+80%"
function Format.Percent(fraction: number): string
	return "+" .. Format.Number(fraction * 100) .. "%"
end

function Format.Time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	elseif m > 0 then
		return string.format("%dm %02ds", m, s)
	end
	return string.format("%ds", s)
end

-- "1 in 9,000"
function Format.OneIn(n: number): string
	local whole = tostring(math.floor(n + 0.5))
	local formatted = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if string.sub(formatted, 1, 1) == "," then
		formatted = string.sub(formatted, 2)
	end
	return "1 in " .. formatted
end

return Format
