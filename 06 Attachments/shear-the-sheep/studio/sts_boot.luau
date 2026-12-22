-- sts_boot.luau: paste into execute_luau after importing export/bundle.rbxmx into ReplicatedFirst. Loads the tools from the bundle, with no HTTP.
local B = game.ReplicatedFirst:WaitForChild("StsBundle")
local function text(n) return loadstring(B[n].Source)() end
loadstring(text("studio__sts_lib"))()
local S = _G.STS
S.newIds = {}
function S.get(p)
	if p == "game/manifest.json" then return text("manifest") end
	local m = B:FindFirstChild(p) or B:FindFirstChild("file__" .. string.gsub(p, "/", "__"))
	assert(m, "not in bundle: " .. p)
	return loadstring(m.Source)()
end
function S.post(t) for k, v in t do S.newIds[k] = v end end
loadstring(text("studio__sts_build"))()
loadstring(text("studio__sts_ui"))()
loadstring(text("studio__sts_install"))()
return "STS tools ready"