local EspLib = {}

local Services = {
    Players = game:GetService("Players"),
    Workspace = game:GetService("Workspace"),
    UserInputService = game:GetService("UserInputService"),
    CoreGui = game:GetService("CoreGui"),
    ReplicatedStorage = game:GetService("ReplicatedStorage")
}

local LocalPlayer = Services.Players.LocalPlayer
local Camera = Services.Workspace.CurrentCamera
local MapFolder = Services.Workspace:WaitForChild("Map"):WaitForChild("Ingame")

local ESPSettings = {
    generatorESP = false,
    itemESP = false,
    buildermanEsp = false,
    pizzaEsp = false,
    pizzaDeliveryEsp = false,
    zombieEsp = false,
    taphTripwireEsp = false,
    tripMineEsp = false,
    twoTimeRespawnEsp = false,
    graffitiEsp = false,
    foldersEsp = false,
    gearEsp = false,

    generatorColor = Color3.fromRGB(200, 100, 200),
    itemColor = Color3.fromRGB(200, 200, 0),
    buildermanColor = Color3.fromRGB(139, 69, 19),
    pizzaColor = Color3.fromRGB(200, 150, 0),
    pizzaDeliveryColor = Color3.fromRGB(200, 100, 100),
    zombieColor = Color3.fromRGB(0, 255, 0),
    taphTripwireColor = Color3.fromRGB(100, 0, 100),
    tripMineColor = Color3.fromRGB(255, 0, 255),
    twoTimeRespawnColor = Color3.fromRGB(0, 150, 200),
    graffitiColor = Color3.fromRGB(255, 255, 255),
    foldersColor = Color3.fromRGB(255, 204, 51),
    gearColor = Color3.fromRGB(255, 170, 0)
}

local GeneratorTypes = {
    FlowServerMinigame = {
        label = "Generator(Flow)",
        color = Color3.fromRGB(80, 220, 255)
    },
    ConnectServerMinigame = {
        label = "Generator(Blob)",
        color = Color3.fromRGB(255, 120, 220)
    },
    LockServerMinigame = {
        label = "Generator(Lock)",
        color = Color3.fromRGB(255, 220, 80)
    },
    GearServerMinigame = {
        label = "Generator(Gear)",
        color = Color3.fromRGB(255, 150, 60)
    }
}

local DummyNames = {
    "PizzaDeliveryRig",
    "Mafiaso1",
    "Mafiaso2",
    "Builderman",
    "Elliot",
    "ShedletskyCORRUPT",
    "ChancecORRUPT",
    "ChanceCORRUPT",
    "Mafia1",
    "Mafia2",
    "Mafia3",
    "Mafia4",
    "Mafia5",
    "Mafia6",
    "Mafia7",
    "Mafia8",
    "Mafia9",
    "GreenGuy",
    "RedGuy",
    "BlueGuy",
    "PurpleGuy",
    "PinkGuy",
    "YellowGuy",
    "OrangeGuy",
    "GreyGuy"
}

local DummyNameLookup = {}

for _, name in ipairs(DummyNames) do
    DummyNameLookup[name] = true
end

local ObjectESPData = {}
local GeneratorPromptData = {}
local Highlights = {}
local Nametags = {}
local ShadowParts = {}

-- 物品只扫描一次，后续由 DescendantAdded / DescendantRemoving 维护。
local ItemModels = {}
local CurrentItemMap = nil
local ItemMapConnections = {}

local AdvancedSettings = {
    Enabled = false,
    OutlineOnly = false,
    ShowNametag = false,
    Color = Color3.fromRGB(0, 255, 255)
}

local AdvancedNames = {
    "HumanoidRootProjectile",
    "Swords",
    "shockwave",
    "Voidstar",
    "Shadow",
    "GroundBulbModel",
    "VineModel",
    "MisterBeast"
}

local AdvancedNameLookup = {}

for _, name in ipairs(AdvancedNames) do
    AdvancedNameLookup[name] = true
end

local AdvancedEntityColors = {
    HumanoidRootProjectile = Color3.fromRGB(255, 0, 0),
    Swords = Color3.fromRGB(0, 255, 0),
    shockwave = Color3.fromRGB(0, 255, 0),
    Voidstar = Color3.fromRGB(160, 32, 240),
    GroundBulbModel = Color3.fromRGB(160, 32, 240),
    VineModel = Color3.fromRGB(160, 32, 240),
    MisterBeast = Color3.fromRGB(160, 32, 240)
}

local AzureSettings = {
    Enabled = false,
    BulbColor = Color3.fromRGB(0, 0, 255),
    VineColor = Color3.fromRGB(0, 255, 0),
    Transparency = 0.9,
    MaxDist = 300
}

local AzurePlantAliases = {
    Vine = "Vine",
    VineModel = "Vine",
    GroundBulb = "GroundBulb",
    GroundBulbModel = "GroundBulb"
}

local AzureRadii = {
    GroundBulb = 30,
    Vine = 20
}

local AzureSpheres = {}
local CleanedUp = false

local AzureFolder = Instance.new("Folder")
AzureFolder.Name = "EspLib_AzureRanges"
AzureFolder.Parent = Services.Workspace

local AlertData = {
    NST = {
        connection = nil
    },
    NEK = {
        connection = nil
    }
}

local function GetAdvancedEntityColor(obj)
    return AdvancedEntityColors[obj.Name] or AdvancedSettings.Color
end

local function IsRagdoll(model)
    local ragdolls = Services.Workspace:FindFirstChild("Ragdolls")

    if not ragdolls then
        return false
    end

    return model:IsDescendantOf(ragdolls) or model.Parent == ragdolls
end

local function IsGeneratorRoot(model)
    return model:IsA("Model")
        and model:FindFirstChild("Positions") ~= nil
        and model:FindFirstChild("Instances") ~= nil
end

local function GetGeneratorPart(model)
    if not model then
        return nil
    end

    local main = model:FindFirstChild("Main")

    if main and main:IsA("BasePart") then
        return main
    end

    local instances = model:FindFirstChild("Instances")

    if instances then
        local generator = instances:FindFirstChild("Generator")

        if generator then
            local cube = generator:FindFirstChild("Cube.003")

            if cube and cube:IsA("BasePart") then
                return cube
            end

            for _, v in ipairs(generator:GetDescendants()) do
                if v:IsA("BasePart") then
                    return v
                end
            end
        end

        for _, v in ipairs(instances:GetDescendants()) do
            if v:IsA("BasePart")
                and tostring(v.Name):lower():find("cube")
            then
                return v
            end
        end
    end

    for _, v in ipairs(model:GetDescendants()) do
        if v:IsA("BasePart") and v.Name:lower():find("cube") then
            return v
        end
    end

    for _, v in ipairs(model:GetDescendants()) do
        if v:IsA("BasePart") then
            return v
        end
    end

    return nil
end

local function GetGeneratorBar(model)
    local instances = model:FindFirstChild("Instances")
    local generator = instances and instances:FindFirstChild("Generator")
    local progress = generator and generator:FindFirstChild("Progress")
    local barUI = progress and progress:FindFirstChild("BarUI")

    return barUI and barUI:FindFirstChild("Bar")
end

local function GetGeneratorProgress(model)
    local progress = model:FindFirstChild("Progress")

    if progress and progress:IsA("ValueBase") then
        return math.clamp(tonumber(progress.Value) or 0, 0, 100)
    end

    local bar = GetGeneratorBar(model)

    if bar then
        return math.clamp(bar.Size.X.Scale * 100, 0, 100)
    end

    return nil
end

local function WatchGeneratorPrompt(model)
    if GeneratorPromptData[model] then
        return
    end

    local main = model:FindFirstChild("Main")
    local prompt = main and main:FindFirstChildOfClass("ProximityPrompt")

    if not prompt then
        return
    end

    local state = {
        lastTrue = prompt.Enabled and tick() or 0,
        done = false,
        connection = nil
    }

    state.connection = prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
        if prompt.Enabled then
            state.lastTrue = tick()
        elseif tick() - state.lastTrue < 1.5 then
            state.done = true
        end
    end)

    GeneratorPromptData[model] = state
end

local function RemoveGeneratorPrompt(model)
    local state = GeneratorPromptData[model]

    if not state then
        return
    end

    if state.connection then
        state.connection:Disconnect()
    end

    GeneratorPromptData[model] = nil
end

local function IsGeneratorDone(model)
    local state = GeneratorPromptData[model]

    if state and state.done then
        return true
    end

    if model:GetAttribute("CompletedGenPuzzle") == true then
        return true
    end

    local progress = GetGeneratorProgress(model)

    if progress and progress >= 99 then
        return true
    end

    return false
end

local function UpdateGeneratorVisual(data)
    if not data or not data.model or not data.model.Parent then
        return
    end

    local info = GeneratorTypes[data.model:GetAttribute("Puzzle")] or {
        label = "发电机",
        color = Color3.fromRGB(200, 200, 200)
    }

    if data.nameLabel then
        data.nameLabel.Text = info.label
        data.nameLabel.TextColor3 = info.color
    end

    if data.progressLabel then
        local progress = GetGeneratorProgress(data.model)

        data.progressLabel.Text = progress
            and string.format(
                "Progress: %d%%",
                math.floor(progress + 0.5)
            )
            or "Progress: --"

        data.progressLabel.TextColor3 = info.color
    end

    if data.highlight then
        data.highlight.FillColor = info.color
        data.highlight.OutlineColor = info.color
    end
end

local function CreateNametag(adornee, text, color)
    if Nametags[adornee] then
        pcall(function()
            Nametags[adornee].Parent:Destroy()
        end)

        Nametags[adornee] = nil
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Adornee = adornee
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled = true

    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = text
    textLabel.TextColor3 = color
    textLabel.TextStrokeTransparency = 0
    textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    textLabel.Font = Enum.Font.GothamBold
    textLabel.TextSize = 6
    textLabel.Parent = billboard

    billboard.Parent = adornee
    Nametags[adornee] = textLabel
end

local function CreateESP(
    model,
    color,
    isGenerator,
    isItem,
    isPizza,
    isPizzaDelivery,
    isZombie,
    isTaph,
    isTripMine,
    isRespawn,
    isGraffiti,
    isFolders,
    isBuilderman,
    isGear
)
    if not model or not model.Parent then
        return
    end

    if model:FindFirstChild("TAOWARE_Highlight") then
        return
    end

    if isGenerator and IsGeneratorDone(model) then
        return
    end

    if IsRagdoll(model) then
        return
    end

    local targetPart
    local generatorInfo

    if isGenerator then
        targetPart = GetGeneratorPart(model)

        generatorInfo = GeneratorTypes[model:GetAttribute("Puzzle")] or {
            label = "发电机",
            color = Color3.fromRGB(200, 200, 200)
        }

        color = generatorInfo.color
    elseif isItem then
        targetPart = model:FindFirstChild("ItemRoot")
    elseif isPizza
        or isPizzaDelivery
        or isZombie
        or isGraffiti
        or isFolders
        or isBuilderman
        or isGear
    then
        targetPart = model:IsA("BasePart") and model
            or model:FindFirstChildWhichIsA("BasePart", true)
    elseif isTaph or isTripMine or isRespawn then
        targetPart = model:IsA("Model") and (
            GetGeneratorPart(model)
            or model.PrimaryPart
            or model:FindFirstChildWhichIsA("BasePart", true)
        ) or model
    end

    if not targetPart then
        return
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "TAOWARE_Highlight"
    highlight.Adornee = model
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = isGenerator and 0.65 or 0.7
    highlight.OutlineTransparency = isGenerator and 0.1 or 0.3
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = model

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "TAOWARE_Billboard"
    billboard.Adornee = targetPart
    billboard.Size = isGenerator
        and UDim2.new(0, 140, 0, 40)
        or UDim2.new(0, 100, 0, 30)
    billboard.StudsOffset = isGenerator
        and Vector3.new(0, 5, 0)
        or Vector3.new(0, 4, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = model

    if isGenerator then
        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
        nameLabel.Position = UDim2.new(0, 0, 0, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = generatorInfo.label
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextColor3 = color
        nameLabel.TextSize = 14
        nameLabel.TextStrokeTransparency = 0.3
        nameLabel.Parent = billboard

        local progressLabel = Instance.new("TextLabel")
        progressLabel.Size = UDim2.new(1, 0, 0.5, 0)
        progressLabel.Position = UDim2.new(0, 0, 0.5, 0)
        progressLabel.BackgroundTransparency = 1
        progressLabel.Text = "Progress: --"
        progressLabel.Font = Enum.Font.GothamBold
        progressLabel.TextColor3 = color
        progressLabel.TextSize = 12
        progressLabel.TextStrokeTransparency = 0.3
        progressLabel.Parent = billboard

        local espData = {
            model = model,
            nameLabel = nameLabel,
            progressLabel = progressLabel,
            highlight = highlight,
            billboard = billboard,
            isGenerator = true
        }

        table.insert(ObjectESPData, espData)
        UpdateGeneratorVisual(espData)
    else
        local displayName = model.Name

        if isPizza then
            displayName = "Pizza"
        elseif isPizzaDelivery then
            displayName = "Pizza Delivery"
        elseif isZombie then
            displayName = "Zombie"
        elseif isTaph then
            displayName = "Tripwire"
        elseif isTripMine then
            displayName = "Tripmine"
        elseif isRespawn then
            displayName = "Respawn Point"
        elseif isGraffiti then
            displayName = "Graffiti"
        elseif isFolders then
            displayName = "Mission Folder"
        elseif isGear then
            displayName = "齿轮"
        elseif isBuilderman then
            if model.Name == "BuildermanDispenser" then
                displayName = "Builderman Dispenser"
            elseif model.Name == "BuildermanSentry" then
                displayName = "Builderman Sentry"
            end
        end

        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.Text = displayName
        textLabel.Font = Enum.Font.GothamBlack
        textLabel.TextColor3 = color
        textLabel.TextSize = 8
        textLabel.TextStrokeTransparency = 0.6
        textLabel.Parent = billboard

        table.insert(ObjectESPData, {
            model = model,
            highlight = highlight,
            billboard = billboard,
            textLabel = textLabel,
            type = displayName,
            isGenerator = false
        })
    end
end

local function RemoveESP(model)
    if not model then
        return
    end

    for i = #ObjectESPData, 1, -1 do
        if ObjectESPData[i].model == model then
            table.remove(ObjectESPData, i)
        end
    end

    pcall(function()
        local highlight = model:FindFirstChild("TAOWARE_Highlight")
        local billboard = model:FindFirstChild("TAOWARE_Billboard")

        if highlight then
            highlight:Destroy()
        end

        if billboard then
            billboard:Destroy()
        end
    end)
end

local function DisconnectItemMapConnections()
    for _, connection in ipairs(ItemMapConnections) do
        connection:Disconnect()
    end

    table.clear(ItemMapConnections)
end

local function UntrackItem(model)
    if ItemModels[model] then
        ItemModels[model] = nil
        RemoveESP(model)
    end
end

local function TrackItemRoot(itemRoot)
    if itemRoot.Name ~= "ItemRoot" then
        return
    end

    local itemModel = itemRoot.Parent

    if itemModel and itemModel:IsA("Model") then
        ItemModels[itemModel] = itemRoot
    end
end

local function BindItemMap(ingameMap)
    if CurrentItemMap == ingameMap then
        return
    end

    DisconnectItemMapConnections()

    for itemModel in pairs(ItemModels) do
        RemoveESP(itemModel)
    end

    table.clear(ItemModels)
    CurrentItemMap = ingameMap

    if not ingameMap then
        return
    end

    for _, descendant in ipairs(ingameMap:GetDescendants()) do
        TrackItemRoot(descendant)
    end

    table.insert(ItemMapConnections, ingameMap.DescendantAdded:Connect(function(descendant)
        TrackItemRoot(descendant)
    end))

    table.insert(ItemMapConnections, ingameMap.DescendantRemoving:Connect(function(descendant)
        if descendant.Name == "ItemRoot" then
            local itemModel = descendant.Parent

            if itemModel and ItemModels[itemModel] == descendant then
                UntrackItem(itemModel)
            end
        end

        if ItemModels[descendant] then
            UntrackItem(descendant)
        end
    end))
end

local function UpdateItems(ingameMap)
    BindItemMap(ingameMap)

    for itemModel, itemRoot in pairs(ItemModels) do
        if not itemModel.Parent
            or not itemRoot.Parent
            or itemRoot.Parent ~= itemModel
            or not itemModel:IsDescendantOf(ingameMap)
        then
            UntrackItem(itemModel)
        elseif ESPSettings.itemESP
            and not itemModel:FindFirstChild("TAOWARE_Highlight")
        then
            CreateESP(
                itemModel,
                ESPSettings.itemColor,
                false,
                true,
                false,
                false,
                false,
                false,
                false,
                false,
                false,
                false,
                false
            )
        elseif not ESPSettings.itemESP then
            RemoveESP(itemModel)
        end
    end
end

local function AddHighlightAdvanced(obj, config)
    if Highlights[obj] then
        pcall(function()
            Highlights[obj]:Destroy()
        end)

        Highlights[obj] = nil
    end

    local entityColor = GetAdvancedEntityColor(obj)
    local highlight = Instance.new("Highlight")

    highlight.Adornee = obj
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Enabled = config.Enabled
    highlight.OutlineColor = entityColor
    highlight.FillColor = entityColor
    highlight.OutlineTransparency = 0

    local alwaysFill = table.find({
        "PizzaDeliveryRig",
        "HumanoidRootProjectile",
        "Swords",
        "shockwave",
        "Voidstar",
        "Shadow"
    }, obj.Name)

    highlight.FillTransparency = config.OutlineOnly and 1
        or (alwaysFill and 0.65 or 1)

    highlight.Parent = obj
    Highlights[obj] = highlight

    obj.AncestryChanged:Connect(function(_, parent)
        if not parent then
            if Highlights[obj] then
                pcall(function()
                    Highlights[obj]:Destroy()
                end)

                Highlights[obj] = nil
            end

            if Nametags[obj] then
                pcall(function()
                    Nametags[obj].Parent:Destroy()
                end)

                Nametags[obj] = nil
            end

            ShadowParts[obj] = nil
        end
    end)
end

local function HandleAdvanced(obj)
    if AdvancedNameLookup[obj.Name]
        or (
            obj.Name == "Shadow"
            and obj.Parent
            and obj.Parent.Name == "Shadows"
        )
    then
        AddHighlightAdvanced(obj, AdvancedSettings)
    end

    if obj:IsA("BasePart")
        and obj.Name == "Shadow"
        and obj.Parent
        and obj.Parent.Name == "Shadows"
    then
        ShadowParts[obj] = true

        if AdvancedSettings.Enabled then
            obj.Color = Color3.new(0, 1, 1)
            obj.Transparency = 0.5
        end
    end
end

for _, v in ipairs(MapFolder:GetDescendants()) do
    HandleAdvanced(v)
end

MapFolder.DescendantAdded:Connect(HandleAdvanced)

local function UpdateAdvancedHighlights()
    for obj, highlight in pairs(Highlights) do
        if not highlight or not highlight.Parent then
            Highlights[obj] = nil
            continue
        end

        local entityColor = GetAdvancedEntityColor(obj)

        highlight.Enabled = AdvancedSettings.Enabled
        highlight.OutlineColor = entityColor
        highlight.FillColor = entityColor
        highlight.OutlineTransparency = 0
        highlight.FillTransparency = AdvancedSettings.OutlineOnly
            and 1
            or 0.65

        if AdvancedSettings.ShowNametag then
            local nameText = obj.Name

            if Nametags[obj] then
                Nametags[obj].Text = nameText
                Nametags[obj].TextColor3 = entityColor
            else
                CreateNametag(obj, nameText, entityColor)
            end
        elseif Nametags[obj] then
            pcall(function()
                Nametags[obj].Parent:Destroy()
            end)

            Nametags[obj] = nil
        end
    end

    for obj in pairs(ShadowParts) do
        if obj and obj.Parent then
            if AdvancedSettings.Enabled then
                obj.Color = Color3.new(0, 1, 1)
                obj.Transparency = 0.5
            end
        else
            ShadowParts[obj] = nil
        end
    end
end

local function GetDynamicBase(name)
    local separator = string.find(name, "'s ", 1, true)

    if separator and separator > 1 then
        return string.sub(name, separator + 3)
    end

    return nil
end

local function GetAzurePlantKind(obj, ingame)
    if obj.Parent ~= ingame then
        return nil
    end

    local base = GetDynamicBase(obj.Name)

    if not base then
        return nil
    end

    return AzurePlantAliases[base]
end

local function GetAzurePart(obj)
    if obj:IsA("BasePart") then
        return obj
    end

    if obj:IsA("Model") and obj.PrimaryPart then
        return obj.PrimaryPart
    end

    return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function GetAzureColor(kind)
    return kind == "GroundBulb"
        and AzureSettings.BulbColor
        or AzureSettings.VineColor
end

local function RemoveAzureSphere(obj)
    local record = AzureSpheres[obj]

    if not record then
        return
    end

    if record.sphere then
        record.sphere:Destroy()
    end

    if record.aura then
        record.aura:Destroy()
    end

    AzureSpheres[obj] = nil
end

local function ClearAzureSpheres()
    for obj in pairs(AzureSpheres) do
        RemoveAzureSphere(obj)
    end
end

local function CreateAzureSphere(obj, kind, part)
    local record = AzureSpheres[obj]

    if record
        and record.sphere
        and record.sphere.Parent
        and record.aura
        and record.aura.Parent
    then
        record.kind = kind
        record.part = part
        record.sphere.Adornee = part
        record.aura.Adornee = part
        return record
    end

    if record then
        RemoveAzureSphere(obj)
    end

    local radius = AzureRadii[kind]
    local color = GetAzureColor(kind)

    local sphere = Instance.new("SphereHandleAdornment")
    sphere.Name = "AzureRangeSphere"
    sphere.Adornee = part
    sphere.AlwaysOnTop = true
    sphere.ZIndex = 10
    sphere.Radius = radius
    sphere.Color3 = color
    sphere.Transparency = 0.9
    sphere.Parent = AzureFolder

    local aura = Instance.new("CylinderHandleAdornment")
    aura.Name = "AzureRangeAura"
    aura.Adornee = part
    aura.Height = 0.1
    aura.Radius = radius
    aura.InnerRadius = radius - 0.1
    aura.AlwaysOnTop = true
    aura.Transparency = 0
    aura.ZIndex = 10
    aura.CFrame = CFrame.Angles(math.rad(90), 0, 0)
    aura.Color3 = color
    aura.Parent = AzureFolder

    record = {
        kind = kind,
        part = part,
        sphere = sphere,
        aura = aura
    }

    AzureSpheres[obj] = record

    return record
end

local function UpdateAzureSphere(record, kind, part, visible)
    local sphere = record.sphere
    local aura = record.aura

    if not sphere or not sphere.Parent or not aura or not aura.Parent then
        return
    end

    local radius = AzureRadii[kind]
    local color = GetAzureColor(kind)

    record.kind = kind
    record.part = part

    sphere.Adornee = part
    sphere.Radius = radius
    sphere.Color3 = color
    sphere.Transparency = math.clamp(
        tonumber(AzureSettings.Transparency) or 0.9,
        0,
        1
    )
    sphere.Visible = visible

    aura.Adornee = part
    aura.Height = 0.1
    aura.Radius = radius
    aura.InnerRadius = radius - 0.1
    aura.CFrame = CFrame.Angles(math.rad(90), 0, 0)
    aura.Color3 = color
    aura.Transparency = 0
    aura.Visible = visible
end

local function UpdateAzurePlants()
    if not AzureSettings.Enabled then
        ClearAzureSpheres()
        return
    end

    local map = Services.Workspace:FindFirstChild("Map")
    local ingame = map and map:FindFirstChild("Ingame")

    if not ingame then
        ClearAzureSpheres()
        return
    end

    local character = LocalPlayer.Character
    local rootPart = character
        and character:FindFirstChild("HumanoidRootPart")

    local seen = {}

    for _, obj in ipairs(ingame:GetChildren()) do
        local kind = GetAzurePlantKind(obj, ingame)

        if kind then
            local part = GetAzurePart(obj)

            if part then
                seen[obj] = true

                local record = CreateAzureSphere(obj, kind, part)
                local visible = true

                if rootPart then
                    local distance = (
                        rootPart.Position - part.Position
                    ).Magnitude

                    visible = distance <= AzureSettings.MaxDist
                end

                UpdateAzureSphere(record, kind, part, visible)
            end
        end
    end

    for obj in pairs(AzureSpheres) do
        if not seen[obj] or not obj.Parent then
            RemoveAzureSphere(obj)
        end
    end
end

local function UpdateGenerators(mapFolder)
    local seen = {}

    for _, descendant in ipairs(mapFolder:GetDescendants()) do
        if IsGeneratorRoot(descendant) then
            seen[descendant] = true
            WatchGeneratorPrompt(descendant)

            local done = IsGeneratorDone(descendant)

            if ESPSettings.generatorESP
                and not done
                and not descendant:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    descendant,
                    ESPSettings.generatorColor,
                    true,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.generatorESP or done then
                RemoveESP(descendant)
            end
        end
    end

    for model in pairs(GeneratorPromptData) do
        if not seen[model] or not model.Parent then
            RemoveGeneratorPrompt(model)
            RemoveESP(model)
        end
    end

    for i = #ObjectESPData, 1, -1 do
        local data = ObjectESPData[i]

        if data.isGenerator then
            if not seen[data.model] or not data.model.Parent then
                RemoveESP(data.model)
            else
                UpdateGeneratorVisual(data)
            end
        end
    end
end

local function UpdateESP()
    local mapFolder = Services.Workspace:FindFirstChild("Map")

    if not mapFolder or not mapFolder:FindFirstChild("Ingame") then
        for i = #ObjectESPData, 1, -1 do
            RemoveESP(ObjectESPData[i].model)
        end

        for model in pairs(GeneratorPromptData) do
            RemoveGeneratorPrompt(model)
        end

        BindItemMap(nil)
        ClearAzureSpheres()
        return
    end

    local ingame = mapFolder.Ingame

    UpdateGenerators(mapFolder)
    UpdateItems(ingame:FindFirstChild("Map"))

    -- Builderman 与重生点共用一次遍历，避免重复扫描同一棵实例树。
    for _, obj in ipairs(ingame:GetDescendants()) do
        if obj:IsA("Model") and (
            obj.Name == "BuildermanDispenser"
            or obj.Name == "BuildermanSentry"
        ) then
            if ESPSettings.buildermanEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    obj,
                    ESPSettings.buildermanColor,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    true
                )
            elseif not ESPSettings.buildermanEsp then
                RemoveESP(obj)
            end
        end

        if obj.Name
            and tostring(obj.Name):lower():find("respawnlocation")
        then
            local target = obj:IsA("Model") and obj
                or obj:IsA("BasePart") and obj
                or (obj:FindFirstAncestorOfClass("Model") or obj)

            if target and not IsRagdoll(target) then
                if ESPSettings.twoTimeRespawnEsp
                    and not target:FindFirstChild("TAOWARE_Highlight")
                then
                    CreateESP(
                        target,
                        ESPSettings.twoTimeRespawnColor,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        true,
                        false,
                        false,
                        false
                    )
                elseif not ESPSettings.twoTimeRespawnEsp then
                    RemoveESP(target)
                end
            end
        end
    end

    -- Ingame 直属对象只在一次 GetChildren() 中分类处理。
    for _, obj in ipairs(ingame:GetChildren()) do
        if obj.Name == "Pizza" and obj:IsA("BasePart") then
            if ESPSettings.pizzaEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    obj,
                    ESPSettings.pizzaColor,
                    false,
                    false,
                    true,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.pizzaEsp then
                RemoveESP(obj)
            end
        elseif obj:IsA("Model") and DummyNameLookup[obj.Name] then
            if ESPSettings.pizzaDeliveryEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
                and obj:FindFirstChild("HumanoidRootPart")
            then
                CreateESP(
                    obj,
                    ESPSettings.pizzaDeliveryColor,
                    false,
                    false,
                    false,
                    true,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.pizzaDeliveryEsp then
                RemoveESP(obj)
            end
        elseif obj.Name == "1x1x1x1Zombie" and obj:IsA("Model") then
            if ESPSettings.zombieEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
                and obj:FindFirstChild("HumanoidRootPart")
            then
                CreateESP(
                    obj,
                    ESPSettings.zombieColor,
                    false,
                    false,
                    false,
                    false,
                    true,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.zombieEsp then
                RemoveESP(obj)
            end
        end

        if obj.Name:match("TaphTripwire$") and obj:IsA("Model") then
            if ESPSettings.taphTripwireEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    obj,
                    ESPSettings.taphTripwireColor,
                    false,
                    false,
                    false,
                    false,
                    false,
                    true,
                    false,
                    false,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.taphTripwireEsp then
                RemoveESP(obj)
            end
        end

        if obj.Name == "SubspaceTripmine" and obj:IsA("Model") then
            if ESPSettings.tripMineEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    obj,
                    ESPSettings.tripMineColor,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    true,
                    false,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.tripMineEsp then
                RemoveESP(obj)
            end
        end

        if obj.Name == "GraffitiCL" and obj:IsA("BasePart") then
            if ESPSettings.graffitiEsp
                and not obj:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    obj,
                    ESPSettings.graffitiColor,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    true,
                    false,
                    false,
                    false
                )
            elseif not ESPSettings.graffitiEsp then
                RemoveESP(obj)
            end
        end
    end

    local ingameMap = ingame:FindFirstChild("Map")
    local gearsFolder = ingameMap and ingameMap:FindFirstChild("GearsTest")

    if gearsFolder then
        for _, gear in ipairs(gearsFolder:GetChildren()) do
            if gear.Name == "Gear" then
                if ESPSettings.gearEsp
                    and not gear:FindFirstChild("TAOWARE_Highlight")
                then
                    CreateESP(
                        gear,
                        ESPSettings.gearColor,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        false,
                        true
                    )
                elseif not ESPSettings.gearEsp then
                    RemoveESP(gear)
                end
            end
        end
    end

    for _, folder in ipairs(Services.Workspace:GetChildren()) do
        if folder:IsA("MeshPart") and folder.Name == "Model" then
            if ESPSettings.foldersEsp
                and not folder:FindFirstChild("TAOWARE_Highlight")
            then
                CreateESP(
                    folder,
                    ESPSettings.foldersColor,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    false,
                    true,
                    false
                )
            elseif not ESPSettings.foldersEsp then
                RemoveESP(folder)
            end
        end
    end
end

task.spawn(function()
    while not CleanedUp and task.wait(1) do
        UpdateESP()
    end
end)

task.spawn(function()
    while not CleanedUp and task.wait(0.5) do
        UpdateAdvancedHighlights()
    end
end)

task.spawn(function()
    while not CleanedUp and task.wait(0.1) do
        UpdateAzurePlants()
    end
end)

function EspLib.GetSettings()
    return ESPSettings
end

function EspLib.GetAdvancedSettings()
    return AdvancedSettings
end

function EspLib.GetAzureSettings()
    return AzureSettings
end

function EspLib.SetNSTAlert(state, Library)
    if AlertData.NST.connection then
        AlertData.NST.connection:Disconnect()
        AlertData.NST.connection = nil
    end

    if state then
        AlertData.NST.connection = Services.Workspace.Map.Ingame.DescendantAdded:Connect(function(v)
            if v.Name == "SubspaceTripmine"
                and Library
                and Library.Notify
            then
                Library:Notify("Tripmine spawned!")
            end
        end)
    end
end

function EspLib.SetNEKAlert(state, Library)
    if AlertData.NEK.connection then
        AlertData.NEK.connection:Disconnect()
        AlertData.NEK.connection = nil
    end

    if state then
        AlertData.NEK.connection = Services.Workspace.DescendantAdded:Connect(function(v)
            if v:IsA("Model") and DummyNameLookup[v.Name] then
                if Library and Library.Notify then
                    Library:Notify(
                        "Entity '" .. v.Name .. "' spawned!"
                    )
                end
            elseif v:IsA("Model")
                and v.Name == "1x1x1x1Zombie"
            then
                if Library and Library.Notify then
                    Library:Notify("Zombie spawned!")
                end
            end
        end)
    end
end

function EspLib.Cleanup()
    CleanedUp = true

    if AlertData.NST.connection then
        AlertData.NST.connection:Disconnect()
        AlertData.NST.connection = nil
    end

    if AlertData.NEK.connection then
        AlertData.NEK.connection:Disconnect()
        AlertData.NEK.connection = nil
    end

    DisconnectItemMapConnections()
    CurrentItemMap = nil
    table.clear(ItemModels)

    for model in pairs(GeneratorPromptData) do
        RemoveGeneratorPrompt(model)
    end

    for i = #ObjectESPData, 1, -1 do
        RemoveESP(ObjectESPData[i].model)
    end

    for obj, highlight in pairs(Highlights) do
        if highlight then
            highlight:Destroy()
        end

        Highlights[obj] = nil
    end

    for adornee, textLabel in pairs(Nametags) do
        if textLabel and textLabel.Parent then
            textLabel.Parent:Destroy()
        end

        Nametags[adornee] = nil
    end

    ClearAzureSpheres()
    AzureFolder:Destroy()
end

return EspLib
