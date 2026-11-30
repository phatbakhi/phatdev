--[[
    ======================================================
      TANPHAT HUB — HOP BOSS EDITION
      Chỉ giữ giao diện (Banana UI lib) + 1 tab "Hop Boss".
      Toàn bộ farm/combat/shop cũ đã bị gỡ theo yêu cầu.
    ======================================================
    CẤU HÌNH BẮT BUỘC trước khi dùng:
    1) API_KEY  -> lấy ở: https://applephat.freedev.app/index.php?page=apikey
    2) Người dùng tự nhập key script qua hộp thoại khi mở hub (script_key)
]]

local API_KEY     = "PASTE_YOUR_APIKEY_HERE"
local HOST         = "https://applephat.freedev.app"
local HOPBOSS_URL  = HOST .. "/index.php?page=apihopboss"
local SAVE_FILE     = "savekeytanphathub.txt"

local Players        = game:GetService("Players")
local HttpService    = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting       = game:GetService("Lighting")
local plr            = Players.LocalPlayer

-- ---------------------------------------------------------------
-- KEY (dùng lại hệ lưu key cũ, không hiện menu nhập lại nếu đã có)
-- ---------------------------------------------------------------
local function loadKeyFromFile()
	if isfile and readfile and isfile(SAVE_FILE) then
		local ok, content = pcall(readfile, SAVE_FILE)
		if ok and content and content:gsub("%s", "") ~= "" then
			return (content:gsub("^%s+", ""):gsub("%s+$", ""))
		end
	end
	return nil
end
local function getHWID()
	local ok, v
	if gethwid then ok, v = pcall(gethwid) end
	if ok and v and tostring(v) ~= "" then return tostring(v) end
	return tostring(game.JobId)
end

local scriptKey = (type(script_key) == "string" and script_key ~= "" and script_key)
	or (type(_G) == "table" and type(_G.script_key) == "string" and _G.script_key)
	or (type(getgenv) == "function" and type(getgenv().script_key) == "string" and getgenv().script_key)
	or loadKeyFromFile()
	or ""

-- ---------------------------------------------------------------
-- LOAD UI LIBRARY (giữ nguyên, chỉ UI)
-- ---------------------------------------------------------------
local uiSource = game:HttpGet("https://raw.githubusercontent.com/bloxfruitsnokey/Banana/refs/heads/main/Banana/ui.luau")
local oldLogoLine = '["Logo Image"] = "rbxassetid://5009915795",'
local newLogoLine = '["Logo Image"] = "rbxassetid://105588084118331",'
local logoStart, logoEnd = string.find(uiSource, oldLogoLine, 1, true)
if logoStart then
	uiSource = string.sub(uiSource, 1, logoStart - 1) .. newLogoLine .. string.sub(uiSource, logoEnd + 1)
else
	local replaced
	uiSource, replaced = string.gsub(uiSource, 'rbxassetid://5009915795', 'rbxassetid://105588084118331', 1)
	if replaced == 0 then warn("TanPhat Hub: không tìm thấy logo mặc định của UI lib.") end
end
local toggleImageLine = 'imgHide.Image = getgenv().UIColor["Logo Image"]'
local forcedToggleImageLine = 'imgHide.Image = "rbxassetid://105588084118331"'
local toggleStart, toggleEnd = string.find(uiSource, toggleImageLine, 1, true)
if toggleStart then
	uiSource = string.sub(uiSource, 1, toggleStart - 1) .. forcedToggleImageLine .. string.sub(uiSource, toggleEnd + 1)
end

local lib = loadstring(uiSource)()

-- TanPhat Hub: red GUI theme
local TanPhatBlue = Color3.fromRGB(220, 30, 30)
local TanPhatBlueLight = Color3.fromRGB(255, 70, 70)
local TanPhatBlueDark = Color3.fromRGB(150, 15, 15)
if getgenv and getgenv().UIColor then
	local ui = getgenv().UIColor
	ui["Border Color"] = TanPhatBlue
	ui["Search Icon Highlight Color"] = TanPhatBlueLight
	ui["Title Text Color"] = TanPhatBlueLight
	ui["Page Selected Color"] = TanPhatBlue
	ui["Section Underline Color"] = TanPhatBlue
	ui["Toggle Border Color"] = TanPhatBlue
	ui["Button Color"] = TanPhatBlue
	ui["Dropdown Selected Color"] = TanPhatBlueLight
	ui["Dropdown Selected Check Color"] = TanPhatBlueDark
	ui["Textbox Highlight Color"] = TanPhatBlue
	ui["Box Highlight Color"] = TanPhatBlue
	ui["Slider Line Color"] = TanPhatBlue
	ui["Slider Highlight Color"] = TanPhatBlueDark
end

local v237 = lib:CreateWindow({
	Title = "TanPhat Hub",
	Subtitle = "Hop Boss Edition",
	Image = "rbxassetid://105588084118331"
})

local t15 = {
	Hop = v237:AddTab("Hop Boss")
}

lib.ToggleUI()

-- ---------------------------------------------------------------
-- GỌI API LẤY DANH SÁCH TARGET (key-gated) — server chỉ cấp quyền +
-- danh sách tên/placeId, việc dò server thật do Lua tự làm bằng
-- Roblox GetServers API (không có hạ tầng để scan hộ hàng ngàn server).
-- ---------------------------------------------------------------
local targets = {}      -- [name] = {placeId=, folder=, note=}
local targetNames = {}  -- thứ tự hiển thị trong dropdown
local apiOk = false

local function fetchTargets()
	local url = HOPBOSS_URL
		.. "?key=" .. HttpService:UrlEncode(scriptKey)
		.. "&hwid=" .. HttpService:UrlEncode(getHWID())
		.. "&apikey=" .. HttpService:UrlEncode(API_KEY)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if not ok then return false, "Không kết nối được server." end
	local decOk, data = pcall(function() return HttpService:JSONDecode(res) end)
	if not decOk or type(data) ~= "table" then return false, "Lỗi phản hồi server." end
	if data.blacklisted == true then return false, "BLACKLIST\nBAI BAI MAN", true end
	if data.expired == true then return false, "Key đã hết hạn vui lòng lấy ở https://applephat.freedev.app//index.php?page=getkeypanel", true end
	if data.hwid_mismatch == true then return false, "Key này đã được nhập ở thiết bị khác", true end
	if data.valid ~= true then return false, "Key không hợp lệ! Lấy key tại https://applephat.freedev.app/index.php?page=getkeypanel", true end

	targets = data.targets or {}
	targetNames = {}
	for name in pairs(targets) do table.insert(targetNames, name) end
	table.sort(targetNames)
	return true
end

-- ---------------------------------------------------------------
-- UI: tab "Hop Boss"
-- ---------------------------------------------------------------
local GRP_Status = t15.Hop:AddLeftGroupbox("Trạng thái")
local StatusLabel = GRP_Status:AddLabel("Trạng thái: Đang khởi động...")

local GRP_HopBoss = t15.Hop:AddLeftGroupbox("Hop Boss")

local SelectedTargets = {}

local function kickPlayer(msg)
	if plr then pcall(function() plr:Kick(msg) end) end
end

-- lấy danh sách target từ API trước khi dựng dropdown
do
	local ok, errMsg, shouldKick = fetchTargets()
	if not ok then
		StatusLabel:SetText("Trạng thái: ❌ " .. tostring(errMsg))
		if shouldKick then
			task.wait(1.2)
			kickPlayer(errMsg)
		end
	else
		apiOk = true
		StatusLabel:SetText("Trạng thái: ✅ Sẵn sàng (" .. #targetNames .. " target)")
	end
end

local BossDropdown
if apiOk and #targetNames > 0 then
	BossDropdown = GRP_HopBoss:AddDropdown("Select_Boss_Hop", {
		Text = "Select boss to hop",
		Values = targetNames,
		Multi = true,
		Default = {},
		Callback = function(p1, p2)
			if type(p1) == "table" then
				SelectedTargets = p1
			elseif type(p1) == "string" then
				SelectedTargets[p1] = p2 and true or nil
			end
		end
	})
else
	GRP_HopBoss:AddLabel("⚠ Không tải được danh sách boss từ server.")
end

local HopInterval = 5 -- giây, mặc định
GRP_HopBoss:AddSlider({
	Text = "Thời gian API hop (giây)",
	Min = 1,
	Max = 10,
	Default = HopInterval,
	Rounding = 0,
	Callback = function(v)
		HopInterval = v
	end
})

local AutoHopEnabled = false

-- ---------------------------------------------------------------
-- LOGIC: check local xem target đã có ở server hiện tại chưa
-- ---------------------------------------------------------------
local function isTargetPresent(name, folder)
	folder = folder or "enemies"
	local ok, result = pcall(function()
		if folder == "moon" then
			local id = Lighting.Sky and Lighting.Sky.MoonTextureId
			return id == "http://www.roblox.com/asset/?id=9709149431" -- 5/5 Full Moon
		elseif folder == "location" then
			local origin = workspace:FindFirstChild("_WorldOrigin")
			local loc = origin and origin:FindFirstChild("Locations")
			return loc and loc:FindFirstChild(name) ~= nil
		else -- "enemies"
			local repl = game:GetService("ReplicatedStorage")
			local enemies = workspace:FindFirstChild("Enemies")
			local shortName = name:gsub(" True Form$", "") -- vd rip_indra True Form -> rip_indra
			return (repl and repl:FindFirstChild(name))
				or (enemies and (enemies:FindFirstChild(name) or enemies:FindFirstChild(shortName)))
				or false
		end
	end)
	return ok and (result and true or false)
end

-- lấy danh sách server public của 1 placeId qua API chính chủ Roblox
local function getPublicServers(placeId)
	if not placeId or placeId == 0 then return {} end
	local url = "https://games.roblox.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=2&limit=100"
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if not ok then return {} end
	local decOk, data = pcall(function() return HttpService:JSONDecode(res) end)
	if not decOk or type(data) ~= "table" or type(data.data) ~= "table" then return {} end
	return data.data
end

local triedJobIds = {}

local function doHopCycle()
	if next(SelectedTargets) == nil then
		StatusLabel:SetText("Trạng thái: ⚠ Chưa chọn boss nào để hop.")
		return
	end

	-- check boss đã chọn có đang ở server hiện tại không
	for name in pairs(SelectedTargets) do
		local info = targets[name]
		if info and isTargetPresent(name, info.folder) then
			StatusLabel:SetText("Trạng thái: ✅ Đã thấy \"" .. name .. "\" ở server này, dừng hop.")
			AutoHopEnabled = false
			return
		end
	end

	-- chưa thấy -> hop. Ưu tiên target đầu tiên có placeId hợp lệ để biết nên nhảy world nào
	local targetPlaceId = game.PlaceId
	for name in pairs(SelectedTargets) do
		local info = targets[name]
		if info and info.placeId and info.placeId ~= 0 then
			targetPlaceId = info.placeId
			break
		end
	end

	StatusLabel:SetText("Trạng thái: 🔎 Đang dò server (placeId " .. tostring(targetPlaceId) .. ")...")
	local servers = getPublicServers(targetPlaceId)
	if #servers == 0 then
		StatusLabel:SetText("Trạng thái: ⚠ Không lấy được danh sách server, thử lại.")
		return
	end

	-- xáo trộn nhẹ + bỏ qua server đã thử + server hiện tại
	for i = #servers, 2, -1 do
		local j = math.random(1, i)
		servers[i], servers[j] = servers[j], servers[i]
	end

	for _, srv in ipairs(servers) do
		if srv.id ~= game.JobId and not triedJobIds[srv.id] then
			triedJobIds[srv.id] = true
			StatusLabel:SetText("Trạng thái: 🚀 Đang hop sang server mới...")
			local ok = pcall(function()
				TeleportService:TeleportToPlaceInstance(targetPlaceId, srv.id, plr)
			end)
			if ok then return end
		end
	end

	StatusLabel:SetText("Trạng thái: ⚠ Hết server để thử trong vòng này, đợi vòng sau.")
	triedJobIds = {} -- reset để vòng sau thử lại từ đầu
end

GRP_HopBoss:AddToggle("Auto_Hop", {
	Text = "Auto Hop",
	Default = false,
	Callback = function(state)
		AutoHopEnabled = state
		if state then
			StatusLabel:SetText("Trạng thái: ▶ Auto Hop đang chạy...")
			task.spawn(function()
				while AutoHopEnabled do
					doHopCycle()
					task.wait(HopInterval)
				end
				if StatusLabel then
					StatusLabel:SetText("Trạng thái: ⏸ Đã dừng Auto Hop.")
				end
			end)
		else
			StatusLabel:SetText("Trạng thái: ⏸ Đã dừng Auto Hop.")
		end
	end
})
