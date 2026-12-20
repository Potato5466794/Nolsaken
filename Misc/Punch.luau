local GuestPunchLib = {}

local Services = {
    Players = game:GetService("Players"),
    RunService = game:GetService("RunService"),
    Workspace = game:GetService("Workspace"),
    ReplicatedStorage = game:GetService("ReplicatedStorage")
}

local LocalPlayer = Services.Players.LocalPlayer
local RemoteEvent = Services.ReplicatedStorage.Modules.Network.Network.RemoteEvent

local State = {
    AutoPunchEnabled = false,
    AutoAimEnabled = true,
    AuraVisible = false,
    AimDuration = 1.1,
    AimSpeed = 0.5,
    PunchRange = 15,
    AimMode = "CharterLock",

    StatusCheckEnabled = false,

    ParryOnlyEnabled = false
}

local humanoidRootPart = nil
local lastPunchTime = 0
local running = false
local connections = {}
local currentTarget = nil
local isPunching = false

local punchAnimIds = {
    ["108911997126897"]=true, ["82137285150006"]=true, ["129843313690921"]=true,
    ["140703210927645"]=true, ["136007065400978"]=true, ["86096387000557"]=true,
    ["87259391926321"]=true, ["86709774283672"]=true, ["108807732150251"]=true,
    ["138040001965654"]=true, ["81905101227053"]=true, ["127777649118195"]=true,
    ["99100240941590"]=true, ["92831180929659"]=true, ["112081768119093"]=true,
    ["117587689359268"]=true, ["91830732867282"]=true, ["91730605416216"]=true,
    ["100184164753080"]=true, ["133475256598240"]=true, ["72007882634344"]=true
}

local KnownKillers = {"c00lkidd","Jason","JohnDoe","1x1x1x1","Noli","Slasher","Sixer","Nosferatu","Azure"}

local Core = Instance.new("CylinderHandleAdornment")
Core.Parent = Services.Workspace
local Glow = Instance.new("CylinderHandleAdornment")
Glow.Parent = Services.Workspace

local function SetCircle(C, Rad, Thick, Trans)
    C.Height = 0.1
    C.Radius = Rad
    C.InnerRadius = Rad - Thick
    C.AlwaysOnTop = true
    C.Transparency = Trans
    C.ZIndex = 10
    C.CFrame = CFrame.Angles(math.rad(90), 0, 0)
end

SetCircle(Core, State.PunchRange, 0.1, 0)
SetCircle(Glow, State.PunchRange + 0.3, 1, 0.7)

local ColdWhite = Color3.fromRGB(240, 245, 255)
Core.Color3 = ColdWhite
Glow.Color3 = ColdWhite

local function getRoot(model)
    return model and (
        model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("RootPart")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("UpperTorso")
    )
end

local function refreshCharacter()
    local char = LocalPlayer.Character
    humanoidRootPart = char and getRoot(char)
end

local cachedAbilityName = nil
local cachedParryStroke = nil
local abilityConns = {}

local function clearAbilityConns()
    for _, c in ipairs(abilityConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(abilityConns)
end

local function refreshParryStroke()
    local an = cachedAbilityName
    if not an or not an.Parent then
        cachedParryStroke = nil
        return
    end
    cachedParryStroke = an:FindFirstChild("ParryStroke")
        or an:FindFirstChild("ParryUIStroke")
end

local function bindAbilityName(an)
    clearAbilityConns()
    cachedAbilityName = an
    cachedParryStroke = nil
    if not an then return end

    refreshParryStroke()

    table.insert(abilityConns, an.ChildAdded:Connect(function(child)
        if child.Name == "ParryStroke" or child.Name == "ParryUIStroke" then
            refreshParryStroke()
        end
    end))

    table.insert(abilityConns, an.ChildRemoved:Connect(function(child)
        if child == cachedParryStroke
            or child.Name == "ParryStroke"
            or child.Name == "ParryUIStroke" then
            refreshParryStroke()
        end
    end))
end

local function syncParryAbility()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    local mainUI = playerGui and playerGui:FindFirstChild("MainUI")
    local container = mainUI and mainUI:FindFirstChild("AbilityContainer")
    local punchFrame = container and container:FindFirstChild("Punch")
    local abilityName = punchFrame and punchFrame:FindFirstChild("AbilityName")

    if abilityName ~= cachedAbilityName then
        bindAbilityName(abilityName)
    end
end

local function hasParryStroke()
    local stroke = cachedParryStroke
    return stroke ~= nil and stroke.Parent == cachedAbilityName
end

local function isTargetVulnerable(model)
    if not State.StatusCheckEnabled then return true end
    if not model then return false end

    local invincible = model:GetAttribute("Invincible")

    if invincible == true or invincible == 1 then return false end

    return true
end

local function findNearestKiller()
    local killers = Services.Workspace:FindFirstChild("Players") and Services.Workspace.Players:FindFirstChild("Killers")
    if not killers then return nil end
    refreshCharacter()
    if not humanoidRootPart then return nil end
    local nearest, nearestDist = nil, math.huge
    for _, model in ipairs(killers:GetChildren()) do

        if isTargetVulnerable(model) then
            local root = getRoot(model)
            if root then
                local dist = (humanoidRootPart.Position - root.Position).Magnitude
                if dist < nearestDist and dist <= State.PunchRange then
                    nearest = model
                    nearestDist = dist
                end
            end
        end
    end
    return nearest
end

local function punch()
    RemoteEvent:FireServer("UseActorAbility", {"Punch"})
end

local function autoPunch()

    if State.ParryOnlyEnabled then
        if not cachedAbilityName or not cachedAbilityName.Parent then
            syncParryAbility()
        end
        refreshParryStroke()
        if not hasParryStroke() then return end
    end

    local now = tick()
    if now - lastPunchTime < 0.25 then return end
    lastPunchTime = now
    task.defer(function()
        if running then
            local killer = findNearestKiller()
            if killer then
                punch()
                currentTarget = killer
                isPunching = true
            end
        end
    end)
end

local function isPlayingPunchAnim(character)
    if not character then return false end
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then return false end
    local animator = humanoid:FindFirstChild("Animator")
    if not animator then return end
    local tracks = animator:GetPlayingAnimationTracks()
    for _, track in pairs(tracks) do
        if track.Animation and track.Animation.AnimationId then
            local id = tostring(track.Animation.AnimationId):match("(%d+)")
            if id and punchAnimIds[id] then
                return true
            end
        end
    end
    return false
end

local function pollActorBlocked(actor)
    if not actor then return end
    local lastBlocked = false
    local conn = Services.RunService.Heartbeat:Connect(function()
        if not running then conn:Disconnect(); return end
        local blocked = actor.Blocked
        if blocked and not lastBlocked then autoPunch() end
        lastBlocked = blocked
    end)
    table.insert(connections, conn)
end

local function hookParryIcon()
    local success, conn = pcall(function()
        return RemoteEvent["[lp]1337ParryIcon"]:Connect(function(enabled)
            if enabled and running then autoPunch() end
        end)
    end)
    if success and conn then table.insert(connections, conn) end
end

local function hookActor()
    local actor = LocalPlayer:FindFirstChild("Actor") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Actor"))
    if not actor then
        local conn = LocalPlayer.CharacterAdded:Connect(function()
            task.wait(0.5)
            hookActor()
        end)
        table.insert(connections, conn)
        return
    end
    if actor.__triggerParryIconSignal then
        local conn = actor.__triggerParryIconSignal:Connect(function(enabled)
            if enabled and running then autoPunch() end
        end)
        table.insert(connections, conn)
    end
    pollActorBlocked(actor)
end

local function startPunch()
    if running then return end
    running = true
    refreshCharacter()
    hookActor()
    hookParryIcon()
    syncParryAbility()
    local conn = Services.RunService.Heartbeat:Connect(function()
        if not running then conn:Disconnect(); return end
        if not LocalPlayer.Character then return end
        local killers = Services.Workspace.Players:FindFirstChild("Killers")
        if killers and #killers:GetChildren() > 0 then autoPunch() end
    end)
    table.insert(connections, conn)
end

local function stopPunch()
    running = false
    isPunching = false
    currentTarget = nil
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    connections = {}
    clearAbilityConns()
    cachedAbilityName = nil
    cachedParryStroke = nil
end

local function getClosestKiller()
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local closest, closestDist = nil, math.huge
    local killersFolder = Services.Workspace:FindFirstChild("Players") and Services.Workspace.Players:FindFirstChild("Killers")
    if killersFolder then
        for _, name in ipairs(KnownKillers) do
            local killer = killersFolder:FindFirstChild(name)

            if killer and isTargetVulnerable(killer) and killer:FindFirstChild("HumanoidRootPart") then
                local root = killer.HumanoidRootPart
                local dist = (root.Position - myRoot.Position).Magnitude
                if dist < closestDist and dist <= State.PunchRange then
                    closest = killer
                    closestDist = dist
                end
            end
        end
    end
    return closest
end

local function applyAim(targetPosition)
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local camera = Services.Workspace.CurrentCamera
    if State.AimMode == "CharterLock" or State.AimMode == "CamLock+CharterLock" then
        local targetPosFlat = Vector3.new(targetPosition.X, myRoot.Position.Y, targetPosition.Z)
        local direction = (targetPosFlat - myRoot.Position)
        if direction.Magnitude > 0.01 then
            local targetCFrame = CFrame.new(myRoot.Position, myRoot.Position + direction.Unit)
            myRoot.CFrame = myRoot.CFrame:Lerp(targetCFrame, State.AimSpeed)
        end
    end
    if State.AimMode == "CamLock" or State.AimMode == "CamLock+CharterLock" then
        local camPos = camera.CFrame.Position
        local direction = (targetPosition - camPos)
        if direction.Magnitude > 0.01 then
            local targetCFrame = CFrame.lookAt(camPos, camPos + direction.Unit)
            camera.CFrame = camera.CFrame:Lerp(targetCFrame, State.AimSpeed)
        end
    end
end

local function updateAura()
    if not State.AuraVisible then
        Core.Visible = false
        Glow.Visible = false
        return
    end
    local Root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if Root then
        Core.Adornee = Root
        Glow.Adornee = Root
        Core.Visible = true
        Glow.Visible = true
        local radius = State.PunchRange
        Core.Radius = radius
        Core.InnerRadius = radius - 0.1
        Glow.Radius = radius + 0.3
        Glow.InnerRadius = radius + 0.3 - 1
    else
        Core.Visible = false
        Glow.Visible = false
    end
end

task.spawn(function()
    repeat task.wait() until LocalPlayer.Character
    task.wait(1)
    local actor = LocalPlayer:FindFirstChild("Actor") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Actor"))
    if actor then
        if actor.__triggerParryIconSignal then
            local conn = actor.__triggerParryIconSignal:Connect(function(enabled)
                if enabled and running then autoPunch() end
            end)
            table.insert(connections, conn)
        end
        pollActorBlocked(actor)
    end
    LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        if running then
            refreshCharacter()
            hookActor()
            syncParryAbility()
        end
    end)
end)

Services.RunService.RenderStepped:Connect(function()
    if not State.AutoAimEnabled then return end
    local character = LocalPlayer.Character
    if not character then return end

    if isPlayingPunchAnim(character) then
        if not currentTarget then
            local closest = getClosestKiller()
            if closest then
                currentTarget = closest
                isPunching = true
            end
        end
    else
        if isPunching then
            isPunching = false
            currentTarget = nil
        end
    end

    updateAura()
end)

Services.RunService.Heartbeat:Connect(function()
    if not State.AutoAimEnabled then
        currentTarget = nil
        isPunching = false
        return
    end

    if isPunching and currentTarget then

        if not isTargetVulnerable(currentTarget) then
            isPunching = false
            currentTarget = nil
            return
        end

        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if myRoot and currentTarget:FindFirstChild("HumanoidRootPart") then
            local killerRoot = currentTarget.HumanoidRootPart
            applyAim(killerRoot.Position)
        else
            isPunching = false
            currentTarget = nil
        end
    end
end)

function GuestPunchLib.SetAutoPunch(state)
    State.AutoPunchEnabled = state
    if state then startPunch() else stopPunch() end
end

function GuestPunchLib.SetAutoAim(state) State.AutoAimEnabled = state end
function GuestPunchLib.SetAuraVisible(state) State.AuraVisible = state; updateAura() end
function GuestPunchLib.SetPunchRange(val) State.PunchRange = tonumber(val) or 15; updateAura() end
function GuestPunchLib.SetAimMode(mode) State.AimMode = mode end
function GuestPunchLib.SetAimDuration(val) State.AimDuration = tonumber(val) or 1.1 end
function GuestPunchLib.SetAimSpeed(val) State.AimSpeed = tonumber(val) or 0.5 end

function GuestPunchLib.SetStatusCheck(state) State.StatusCheckEnabled = state end
function GuestPunchLib.IsStatusCheckEnabled() return State.StatusCheckEnabled end

function GuestPunchLib.SetParryOnly(state) State.ParryOnlyEnabled = state end
function GuestPunchLib.IsParryOnlyEnabled() return State.ParryOnlyEnabled end

function GuestPunchLib.IsParryWindowOpen() refreshParryStroke(); return hasParryStroke() end

function GuestPunchLib.IsAutoPunchEnabled() return State.AutoPunchEnabled end
function GuestPunchLib.IsAutoAimEnabled() return State.AutoAimEnabled end
function GuestPunchLib.IsAuraVisible() return State.AuraVisible end
function GuestPunchLib.GetPunchRange() return State.PunchRange end

function GuestPunchLib.Cleanup()
    State.AutoPunchEnabled = false
    State.AutoAimEnabled = false
    State.AuraVisible = false
    State.ParryOnlyEnabled = false
    stopPunch()
    Core.Visible = false
    Glow.Visible = false
end

return GuestPunchLib
