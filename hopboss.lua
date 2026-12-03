--[[
    ════════════════════════════════════════════════════
      TANPHAT HUB — NETWORK TRACKER & HOPPER (V3)
      Fix lỗi 773 bằng Hop nội bộ của Blox Fruits
    ════════════════════════════════════════════════════
]]

local HOST        = "https://getkey.tanphathub.site"
local API_GET_BOSS = HOST .. "/?api=get_bosses"
local API_REPORT   = HOST .. "/?api=report_boss"

local Players         = game:GetService("Players")
local HttpService     = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local plr             = Players.LocalPlayer

-- Load Rayfield UI
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "TanPhat Hub",
    LoadingTitle = "Đang tải hệ thống...",
    LoadingSubtitle = "by TanPhat Dev",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false
})

local TabAuto = Window:CreateTab("Auto Quét Server", 4483362458) 
local StatusLabel = TabAuto:CreateLabel("🔴 Chưa bắt đầu")

local TabWeb = Window:CreateTab("Hop Từ Web", 4483362458)
local WebStatusLabel = TabWeb:CreateLabel("🔴 Đang chờ dữ liệu...")

local TabMisc = Window:CreateTab("Misc / Khác", 4483362458)

-- ---------------------------------------------------------------
-- HÀM HOP NỘI BỘ CỦA BLOX FRUITS (TỪ FILE CŨ)
-- ---------------------------------------------------------------
local function InternalHop()
    pcall(function()
        for i = math.random(1, math.random(40, 75)), 100 do
            for k, v in next, game:GetService("ReplicatedStorage").__ServerBrowser:InvokeServer(i) do
                if tonumber(v.Count) < 12 then
                    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, k)
                    return
                end
            end
        end
    end)
end

-- Hàm gửi báo cáo lên Web
local function reportBoss(bossName)
    pcall(function()
        HttpService:PostAsync(API_REPORT, HttpService:JSONEncode({
            job_id = game.JobId, 
            boss_name = bossName
        }), Enum.HttpContentType.ApplicationJson)
    end)
end

-- ---------------------------------------------------------------
-- CÁC HÀM XỬ LÝ
-- ---------------------------------------------------------------
local bossList = {
    "Rip Indra", 
    "Tylant of Skie", 
    "Dough King", 
    "Cake Prince", 
    "Full Moon", 
    "Mirage Island"
}

local SelectedBoss = "Rip Indra"
local isScanning = false
local triedServers = {}

local function checkBossHere()
    if SelectedBoss == "Rip Indra" then
        return workspace:FindFirstChild("rip_indra") or game:GetService("ReplicatedStorage"):FindFirstChild("rip_indra True Form")
    elseif SelectedBoss == "Dough King" then
        return workspace:FindFirstChild("Dough King")
    elseif SelectedBoss == "Tylant of Skie" then
        return workspace:FindFirstChild("Tyrant of the Skies")
    elseif SelectedBoss == "Cake Prince" then
        return workspace:FindFirstChild("Cake Prince")
    elseif SelectedBoss == "Full Moon" then
        local moonId = game:GetService("Lighting").Sky.MoonTextureId
        return moonId == "http://www.roblox.com/asset/?id=9709149431"
    end
    return false
end

local function getServers()
    local placeId = game.PlaceId
    local url = "https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?limit=100"
    local ok, res = pcall(function() return game:HttpGet(url) end)
    
    if ok and res then
        local data = HttpService:JSONDecode(res)
        if data and data.data then return data.data end
    end
    return {}
end

local function doScanAndHop()
    if not isScanning then return end
    
    if checkBossHere() then
        StatusLabel:Set("✅ Đã thấy "..SelectedBoss.."! Đang báo lên Web...")
        reportBoss(SelectedBoss)
        Rayfield:Notify({Title="Thành công", Content="Đã tìm thấy và báo cáo "..SelectedBoss.." lên Web!", Duration=5})
        isScanning = false
        return
    end

    StatusLabel:Set("🔎 Đang quét danh sách server...")
    local servers = getServers()
    
    if #servers == 0 then
        StatusLabel:Set("⚠ Không lấy được server, dùng Hop nội bộ...")
        InternalHop()
        task.wait(3)
        return
    end
    
    for i = #servers, 2, -1 do
        local j = math.random(1, i)
        servers[i], servers[j] = servers[j], servers[i]
    end

    StatusLabel:Set("🚀 Đang thử "..#servers.." server...")
    
    for _, srv in ipairs(servers) do
        if not isScanning then break end
        if srv.id ~= game.JobId and not triedServers[srv.id] then
            triedServers[srv.id] = true
            StatusLabel:Set("🚀 Hop tới server: "..srv.id:sub(1,8).." (Đang tìm "..SelectedBoss..")")
            
            local success = pcall(function()
                TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, plr)
            end)
            
            if not success then
                InternalHop()
            end
            task.wait(3)
            return
        end
    end
    
    StatusLabel:Set("⚠ Đã thử hết 100 server, dùng Hop nội bộ...")
    InternalHop()
    task.wait(30)
    triedServers = {}
end

local function doHopFromWeb()
    WebStatusLabel:Set("🔎 Đang lấy dữ liệu từ Web...")
    local ok, res = pcall(function() return game:HttpGet(API_GET_BOSS) end)
    
    if ok and res then
        local decOk, data = pcall(function() return HttpService:JSONDecode(res) end)
        if decOk and type(data) == "table" then
            for _, srv in ipairs(data) do
                if srv.boss_name == SelectedBoss and srv.job_id ~= game.JobId then
                    WebStatusLabel:Set("🚀 Đang hop tới Server có "..SelectedBoss)
                    local success = pcall(function()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.job_id, plr)
                    end)
                    
                    if not success then
                        WebStatusLabel:Set("⚠ Lỗi 773, chuyển sang Hop nội bộ...")
                        InternalHop()
                    end
                    return
                end
            end
            WebStatusLabel:Set("⚠ Web chưa có ai báo cáo "..SelectedBoss)
            Rayfield:Notify({Title="Thất bại", Content="Không có Server nào trên Web đang có Boss này.", Duration=5})
        end
    else
        WebStatusLabel:Set("❌ Lỗi kết nối đến Web!")
    end
end

-- ---------------------------------------------------------------
-- UI CẤU HÌNH
-- ---------------------------------------------------------------
TabAuto:CreateDropdown({
    Name = "Chọn Boss cần quét",
    Options = bossList,
    CurrentOption = {SelectedBoss},
    MultipleOptions = false,
    Callback = function(Option)
        SelectedBoss = Option[1]
    end,
})

TabAuto:CreateToggle({
    Name = "Bật Auto Quét Server",
    CurrentValue = false,
    Callback = function(Value)
        isScanning = Value
        if Value then
            task.spawn(function()
                while isScanning do
                    doScanAndHop()
                    task.wait(1)
                end
            end)
        else
            StatusLabel:Set("⏸ Đã dừng quét.")
        end
    end,
})

TabAuto:CreateButton({
    Name = "🚀 Quét Ngay (Thủ công)",
    Callback = function()
        isScanning = true
        doScanAndHop()
        isScanning = false
    end,
})

TabWeb:CreateDropdown({
    Name = "Chọn Boss để Hop từ Web",
    Options = bossList,
    CurrentOption = {SelectedBoss},
    MultipleOptions = false,
    Callback = function(Option)
        SelectedBoss = Option[1]
    end,
})

TabWeb:CreateButton({
    Name = "🚀 Hop Vào Server Có Boss",
    Callback = function()
        doHopFromWeb()
    end,
})

-- ---------------------------------------------------------------
-- MISC: AUTO REJOIN VÀ TOGGLE UI
-- ---------------------------------------------------------------
local AutoRejoinEnabled = false
local RejoinScriptUrl = "https://raw.githubusercontent.com/phatbakhi/phatdev/refs/heads/main/applephat.lua"

local function AttemptRejoin()
    if not AutoRejoinEnabled then return end
    local success, err = pcall(function()
        TeleportService:Teleport(game.PlaceId, plr)
    end)
    if not success then
        task.wait(5)
        AttemptRejoin()
    end
end

plr.CharacterAdded:Connect(function()
    if AutoRejoinEnabled and not getgenv().HasLoadedScript then
        task.wait(3)
        getgenv().HasLoadedScript = true
        pcall(function()
            loadstring(game:HttpGet(RejoinScriptUrl))()
        end)
    end
end)

plr.AncestryChanged:Connect(function()
    if AutoRejoinEnabled and not game:IsLoaded() then
        AttemptRejoin()
    end
end)

TabMisc:CreateToggle({
    Name = "Auto Rejoin Khi Disconnect",
    CurrentValue = false,
    Flag = "AutoRejoinToggle",
    Callback = function(Value)
        AutoRejoinEnabled = Value
        if Value then
            Rayfield:Notify({Title="Bật Auto Rejoin", Content="Hệ thống sẽ tự động vào lại và load script khi bị mất kết nối.", Duration=5})
        end
    end,
})

TabMisc:CreateButton({
    Name = "Ẩn / Hiện Menu (Toggle UI)",
    Callback = function()
        Rayfield:Toggle()
    end,
})