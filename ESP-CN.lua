local EuphoriaESP = {}

local Services = {
    Workspace = cloneref(game:GetService("Workspace")),
    RunService = cloneref(game:GetService("RunService")),
    Players = cloneref(game:GetService("Players")),
    CoreGui = game:GetService("CoreGui"),
    Lighting = cloneref(game:GetService("Lighting"))
}

local Workspace, RunService, Players, CoreGui, Lighting =
    Services.Workspace, Services.RunService, Services.Players, Services.CoreGui, Services.Lighting

local lplayer = Players.LocalPlayer
local Cam = Workspace.CurrentCamera

local ESP = {
    Enabled = true,
    MaxDistance = 200,
    FontSize = 11,

    TextLayout = {
        LineGap = 2,
        TopOffset = 4,
        BottomOffset = 4,
    },

    FadeOut = {
        OnDistance = true,
        OnDeath = false,
        OnLeave = false,
    },

    Options = {
        Friendcheck = true,
        FriendcheckRGB = Color3.fromRGB(0, 255, 0),
        Highlight = false,
        HighlightRGB = Color3.fromRGB(255, 0, 0),
    },

    Drawing = {
        Chams = {
            Enabled = true,
            KillerEnabled = true,
            SurvivorEnabled = true,
            Thermal = false,
            FillRGB = Color3.fromRGB(119, 120, 255),
            Fill_Transparency = 50,
            OutlineRGB = Color3.fromRGB(119, 120, 255),
            Outline_Transparency = 50,
            VisibleCheck = false,
            KillerColor = Color3.fromRGB(150, 0, 255),
            SurvivorColor = Color3.fromRGB(0, 255, 255),
        },

        Names = {
            Enabled = false,
            RGB = Color3.fromRGB(255, 255, 255),
            KillerShow = true,
            SurvivorShow = true,
            ShowSkin = false,
            ShowUsername = false,
        },

        StatusLabel = {
            Enabled = true,
            RGB = Color3.fromRGB(255, 200, 0),
            InvincibleText = "[不可命中]",
            StunnedDisabledText = "[不可眩晕]",
        },

        Flags = {
            Enabled = false
        },

        Distances = {
            Enabled = true,
            RGB = Color3.fromRGB(255, 255, 255)
        },

        Healthbar = {
            Enabled = true,
            HealthText = false,
            Lerp = false,
            HealthTextRGB = Color3.fromRGB(119, 120, 255),
            Width = 1.5,
            KillerDefaultColor = Color3.fromRGB(255, 0, 0),
            SurvivorDefaultColor = Color3.fromRGB(0, 255, 0),
        },

        Boxes = {
            Animate = false,
            RotationSpeed = 300,
            Gradient = false,
            GradientRGB1 = Color3.fromRGB(119, 120, 255),
            GradientRGB2 = Color3.fromRGB(0, 0, 0),
            GradientFill = false,
            GradientFillRGB1 = Color3.fromRGB(119, 120, 255),
            GradientFillRGB2 = Color3.fromRGB(0, 0, 0),
            Filled = {
                Enabled = false,
                Transparency = 0.75,
                RGB = Color3.fromRGB(0, 0, 0)
            },
            Full = {
                Enabled = false,
                RGB = Color3.fromRGB(255, 255, 255)
            },
            Corner = {
                Enabled = false,
                RGB = Color3.fromRGB(255, 255, 255)
            },
        },
    },

    Connections = {
        RunService = RunService,
        Running = false,
        PlayerAdded = nil,
        PlayerRemoving = nil,
        FakeNoliThread = nil,
        RenderStepped = nil,
        PlayerData = {},
    },

    Fonts = {},
}

local Euphoria = ESP.Connections
local RotationAngle, Tick = -45, tick()
local ScreenGui = nil
local PlayersFolder = nil
local KillersFolder = nil
local SurvivorsFolder = nil

local function RefreshRoleFolders()
    PlayersFolder = Workspace:FindFirstChild("Players")
    KillersFolder = PlayersFolder and PlayersFolder:FindFirstChild("Killers")
    SurvivorsFolder = PlayersFolder and PlayersFolder:FindFirstChild("Survivors")
end

RefreshRoleFolders()

local function IsKiller(plr, character)
    character = character or plr.Character

    if not character then
        return false
    end

    if KillersFolder and character:IsDescendantOf(KillersFolder) then
        return true
    end

    return plr.Team ~= nil and plr.Team.Name == "Killers"
end

local function IsSurvivor(plr, character)
    character = character or plr.Character

    if plr == lplayer or not character or IsKiller(plr, character) then
        return false
    end

    if SurvivorsFolder and character:IsDescendantOf(SurvivorsFolder) then
        return true
    end

    return plr.Team ~= nil and plr.Team.Name == "Survivors"
end

local function GetRoleName(character)
    if not character then
        return ""
    end

    return character:GetAttribute("ActorDisplayName") or ""
end

local function GetSkinName(character)
    if not character then
        return ""
    end

    return character:GetAttribute("SkinNameDisplay") or ""
end

local function IsFakeNoli(character)
    return character ~= nil
        and character:GetAttribute("ActorDisplayName") == "Noli"
        and character:GetAttribute("IsFakeNoli") == true
end

local function UpdateFakeNolis()
    RefreshRoleFolders()

    if not KillersFolder then
        return
    end

    local noliByUsername = {}

    for _, killer in ipairs(KillersFolder:GetChildren()) do
        if killer:GetAttribute("ActorDisplayName") == "Noli" then
            if killer:GetAttribute("IsFakeNoli") ~= false then
                killer:SetAttribute("IsFakeNoli", false)
            end

            local username = killer:GetAttribute("Username")

            if username then
                local models = noliByUsername[username]

                if not models then
                    models = {}
                    noliByUsername[username] = models
                end

                table.insert(models, killer)
            end
        end
    end

    for _, models in pairs(noliByUsername) do
        if #models > 1 then
            for i = 2, #models do
                if models[i]:GetAttribute("IsFakeNoli") ~= true then
                    models[i]:SetAttribute("IsFakeNoli", true)
                end
            end
        end
    end
end

local function LayoutTextLabels(roleName, statusLabel, name, distance, x, topY, bottomY)
    local lineHeight = math.max(ESP.FontSize + 2, 12)
    local lineGap = ESP.TextLayout.LineGap
    local currentY = topY - ESP.TextLayout.TopOffset

    if name.Visible then
        currentY = currentY - lineHeight / 2
        name.Position = UDim2.new(0, x, 0, currentY)
        currentY = currentY - lineHeight / 2 - lineGap
    end

    if statusLabel.Visible then
        currentY = currentY - lineHeight / 2
        statusLabel.Position = UDim2.new(0, x, 0, currentY)
        currentY = currentY - lineHeight / 2 - lineGap
    end

    if roleName.Visible then
        currentY = currentY - lineHeight / 2
        roleName.Position = UDim2.new(0, x, 0, currentY)
    end

    if distance.Visible then
        distance.Position = UDim2.new(
            0,
            x,
            0,
            bottomY + ESP.TextLayout.BottomOffset + lineHeight / 2
        )
    end
end

local Functions = {}

function Functions.Create(Class, Properties)
    local instance = typeof(Class) == "string" and Instance.new(Class) or Class

    for property, value in pairs(Properties) do
        instance[property] = value
    end

    return instance
end

local function SetText(element, text)
    if element.Text ~= text then
        element.Text = text
    end
end

local function SetTextColor(element, color)
    if element.TextColor3 ~= color then
        element.TextColor3 = color
    end
end

local function SetBackgroundColor(element, color)
    if element.BackgroundColor3 ~= color then
        element.BackgroundColor3 = color
    end
end

local function SetTransparency(element, transparency)
    if element:IsA("TextLabel") then
        if element.TextTransparency ~= transparency then
            element.TextTransparency = transparency
        end
    elseif element:IsA("UIStroke") then
        if element.Transparency ~= transparency then
            element.Transparency = transparency
        end
    elseif element:IsA("Frame") then
        if element.BackgroundTransparency ~= transparency then
            element.BackgroundTransparency = transparency
        end
    end
end

function Functions.FadeOutOnDist(element, distance)
    local transparency = math.max(0.1, 1 - (distance / ESP.MaxDistance))
    SetTransparency(element, 1 - transparency)
end

local function HideESP(data)
    if data.Hidden then
        return
    end

    data.Hidden = true
    data.Box.Visible = false
    data.RoleName.Visible = false
    data.Name.Visible = false
    data.Distance.Visible = false
    data.StatusLabel.Visible = false
    data.Healthbar.Visible = false
    data.BehindHealthbar.Visible = false
    data.HealthText.Visible = false

    for _, corner in ipairs(data.Corners) do
        corner.Visible = false
    end

    data.Chams.Enabled = false
end

local function GetCharacterData(data, plr)
    local character = plr.Character

    if not character then
        data.Character = nil
        data.HRP = nil
        data.Humanoid = nil
        return nil
    end

    if data.Character ~= character then
        data.Character = character
        data.HRP = nil
        data.Humanoid = nil
        data.RoleText = nil
        data.NameText = nil
        data.StatusText = nil
    end

    local hrp = data.HRP

    if not hrp or hrp.Parent ~= character then
        hrp = character:FindFirstChild("HumanoidRootPart")
        data.HRP = hrp
    end

    local humanoid = data.Humanoid

    if not humanoid or humanoid.Parent ~= character then
        humanoid = character:FindFirstChild("Humanoid")
        data.Humanoid = humanoid
    end

    if not hrp or not humanoid then
        return nil
    end

    return character, hrp, humanoid
end

local function ApplyDistanceFade(data, distance)
    if not ESP.FadeOut.OnDistance then
        return
    end

    local transparency = 1 - math.max(0.1, 1 - (distance / ESP.MaxDistance))

    if data.Box.Visible then
        if ESP.Drawing.Boxes.Filled.Enabled then
            SetTransparency(data.Box, transparency)
        end

        if data.Outline.Enabled then
            SetTransparency(data.Outline, transparency)
        end
    end

    local textElements = data.TextElements

    for i = 1, #textElements do
        local element = textElements[i]

        if element.Visible then
            SetTransparency(element, transparency)
        end
    end

    if data.Healthbar.Visible then
        SetTransparency(data.Healthbar, transparency)
        SetTransparency(data.BehindHealthbar, transparency)
    end

    if data.HealthText.Visible then
        SetTransparency(data.HealthText, transparency)
    end

    for _, corner in ipairs(data.Corners) do
        if corner.Visible then
            SetTransparency(corner, transparency)
        end
    end
end

local function CreateESPForPlayer(plr)
    if not ScreenGui or not Euphoria.Running or plr == lplayer then
        return
    end

    local oldData = Euphoria.PlayerData[plr]

    if oldData then
        for _, object in ipairs(oldData.Objects) do
            object:Destroy()
        end

        Euphoria.PlayerData[plr] = nil
    end

    local RoleName = Functions.Create("TextLabel", {
        Parent = ScreenGui,
        Size = UDim2.new(0, 200, 0, 20),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 0),
        Font = Enum.Font.Code,
        TextSize = ESP.FontSize,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        RichText = true,
        Visible = false
    })

    local Name = Functions.Create("TextLabel", {
        Parent = ScreenGui,
        Size = UDim2.new(0, 200, 0, 20),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.Code,
        TextSize = ESP.FontSize,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        RichText = true,
        Visible = false
    })

    local Distance = Functions.Create("TextLabel", {
        Parent = ScreenGui,
        Size = UDim2.new(0, 200, 0, 20),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        TextColor3 = ESP.Drawing.Distances.RGB,
        Font = Enum.Font.Code,
        TextSize = ESP.FontSize,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        RichText = true,
        Visible = false
    })

    local StatusLabel = Functions.Create("TextLabel", {
        Parent = ScreenGui,
        Size = UDim2.new(0, 200, 0, 20),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        TextColor3 = ESP.Drawing.StatusLabel.RGB,
        Font = Enum.Font.Code,
        TextSize = ESP.FontSize,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        RichText = true,
        Visible = false
    })

    local Box = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.75,
        BorderSizePixel = 0,
        Visible = false
    })

    local Gradient1 = Functions.Create("UIGradient", {
        Parent = Box,
        Enabled = ESP.Drawing.Boxes.GradientFill,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, ESP.Drawing.Boxes.GradientFillRGB1),
            ColorSequenceKeypoint.new(1, ESP.Drawing.Boxes.GradientFillRGB2)
        })
    })

    local Outline = Functions.Create("UIStroke", {
        Parent = Box,
        Enabled = ESP.Drawing.Boxes.Gradient,
        Transparency = 0,
        Color = Color3.fromRGB(255, 255, 255),
        LineJoinMode = Enum.LineJoinMode.Miter
    })

    local Gradient2 = Functions.Create("UIGradient", {
        Parent = Outline,
        Enabled = ESP.Drawing.Boxes.Gradient,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, ESP.Drawing.Boxes.GradientRGB1),
            ColorSequenceKeypoint.new(1, ESP.Drawing.Boxes.GradientRGB2)
        })
    })

    local Healthbar = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Visible = false
    })

    local BehindHealthbar = Functions.Create("Frame", {
        Parent = ScreenGui,
        ZIndex = -1,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Visible = false
    })

    local HealthText = Functions.Create("TextLabel", {
        Parent = ScreenGui,
        Size = UDim2.new(0, 200, 0, 20),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.Code,
        TextSize = ESP.FontSize,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        Visible = false
    })

    local Chams = Functions.Create("Highlight", {
        Parent = ScreenGui,
        FillTransparency = 1,
        OutlineTransparency = 0,
        OutlineColor = Color3.fromRGB(119, 120, 255),
        DepthMode = Enum.HighlightDepthMode.Occluded,
        Enabled = false
    })

    local LeftTop = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        BorderSizePixel = 0,
        Visible = false
    })

    local LeftSide = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        BorderSizePixel = 0,
        Visible = false
    })

    local RightTop = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        AnchorPoint = Vector2.new(1, 0),
        BorderSizePixel = 0,
        Visible = false
    })

    local RightSide = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        BorderSizePixel = 0,
        Visible = false
    })

    local BottomSide = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        AnchorPoint = Vector2.new(0, 5),
        BorderSizePixel = 0,
        Visible = false
    })

    local BottomDown = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        AnchorPoint = Vector2.new(0, 1),
        BorderSizePixel = 0,
        Visible = false
    })

    local BottomRightSide = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        AnchorPoint = Vector2.new(1, 1),
        BorderSizePixel = 0,
        Visible = false
    })

    local BottomRightDown = Functions.Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = ESP.Drawing.Boxes.Corner.RGB,
        AnchorPoint = Vector2.new(1, 1),
        BorderSizePixel = 0,
        Visible = false
    })

    Euphoria.PlayerData[plr] = {
        Player = plr,
        Hidden = true,
        Character = nil,
        HRP = nil,
        Humanoid = nil,
        RoleName = RoleName,
        Name = Name,
        Distance = Distance,
        StatusLabel = StatusLabel,
        Box = Box,
        Gradient1 = Gradient1,
        Gradient2 = Gradient2,
        Outline = Outline,
        Healthbar = Healthbar,
        BehindHealthbar = BehindHealthbar,
        HealthText = HealthText,
        Chams = Chams,
        LeftTop = LeftTop,
        LeftSide = LeftSide,
        RightTop = RightTop,
        RightSide = RightSide,
        BottomSide = BottomSide,
        BottomDown = BottomDown,
        BottomRightSide = BottomRightSide,
        BottomRightDown = BottomRightDown,
        Corners = {
            LeftTop,
            LeftSide,
            BottomSide,
            BottomDown,
            RightTop,
            RightSide,
            BottomRightSide,
            BottomRightDown
        },
        TextElements = {
            RoleName,
            Name,
            Distance,
            StatusLabel
        },
        Objects = {
            RoleName,
            Name,
            Distance,
            StatusLabel,
            Box,
            Healthbar,
            BehindHealthbar,
            HealthText,
            Chams,
            LeftTop,
            LeftSide,
            RightTop,
            RightSide,
            BottomSide,
            BottomDown,
            BottomRightSide,
            BottomRightDown
        }
    }
end

local function RenderPlayer(data, now)
    local plr = data.Player

    if not ESP.Enabled then
        HideESP(data)
        return
    end

    local character, hrp, humanoid = GetCharacterData(data, plr)

    if not character or IsFakeNoli(character) then
        HideESP(data)
        return
    end

    local position, onScreen = Cam:WorldToScreenPoint(hrp.Position)
    local distance = (Cam.CFrame.Position - hrp.Position).Magnitude / 3.5714285714

    if not onScreen or distance > ESP.MaxDistance or position.Z <= 0 then
        HideESP(data)
        return
    end

    local isKiller = IsKiller(plr, character)
    local isSurvivor = IsSurvivor(plr, character)

    if not isKiller and not isSurvivor then
        HideESP(data)
        return
    end

    data.Hidden = false

    local size = hrp.Size.Y
    local scaleFactor = (size * Cam.ViewportSize.Y) / (position.Z * 2)
    local w, h = 3 * scaleFactor, 4.5 * scaleFactor
    local left = position.X - w / 2
    local right = position.X + w / 2
    local top = position.Y - h / 2
    local bottom = position.Y + h / 2

    local chams = data.Chams
    chams.Adornee = character

    local chamsSettings = ESP.Drawing.Chams
    local shouldShowChams = chamsSettings.Enabled and (
        (isKiller and chamsSettings.KillerEnabled)
        or (isSurvivor and chamsSettings.SurvivorEnabled)
    )

    chams.Enabled = shouldShowChams

    if shouldShowChams then
        local roleColor = isKiller
            and chamsSettings.KillerColor
            or chamsSettings.SurvivorColor

        if chams.FillColor ~= roleColor then
            chams.FillColor = roleColor
        end

        if chams.OutlineColor ~= roleColor then
            chams.OutlineColor = roleColor
        end

        local fillTrans = chamsSettings.Fill_Transparency / 100
        local outlineTrans = chamsSettings.Outline_Transparency / 100

        if chamsSettings.Thermal then
            local breatheEffect = math.atan(math.sin(now * 2)) * 2 / math.pi
            fillTrans = fillTrans * breatheEffect
            outlineTrans = outlineTrans * breatheEffect
        end

        chams.FillTransparency = fillTrans
        chams.OutlineTransparency = outlineTrans
    end

    chams.DepthMode = chamsSettings.VisibleCheck
        and Enum.HighlightDepthMode.Occluded
        or Enum.HighlightDepthMode.AlwaysOnTop

    local cornerEnabled = ESP.Drawing.Boxes.Corner.Enabled

    if cornerEnabled then
        data.LeftTop.Position = UDim2.new(0, left, 0, top)
        data.LeftTop.Size = UDim2.new(0, w / 5, 0, 1)

        data.LeftSide.Position = UDim2.new(0, left, 0, top)
        data.LeftSide.Size = UDim2.new(0, 1, 0, h / 5)

        data.BottomSide.Position = UDim2.new(0, left, 0, bottom)
        data.BottomSide.Size = UDim2.new(0, 1, 0, h / 5)

        data.BottomDown.Position = UDim2.new(0, left, 0, bottom)
        data.BottomDown.Size = UDim2.new(0, w / 5, 0, 1)

        data.RightTop.Position = UDim2.new(0, right, 0, top)
        data.RightTop.Size = UDim2.new(0, w / 5, 0, 1)

        data.RightSide.Position = UDim2.new(0, right - 1, 0, top)
        data.RightSide.Size = UDim2.new(0, 1, 0, h / 5)

        data.BottomRightSide.Position = UDim2.new(0, right, 0, bottom)
        data.BottomRightSide.Size = UDim2.new(0, 1, 0, h / 5)

        data.BottomRightDown.Position = UDim2.new(0, right, 0, bottom)
        data.BottomRightDown.Size = UDim2.new(0, w / 5, 0, 1)
    end

    for _, corner in ipairs(data.Corners) do
        corner.Visible = cornerEnabled
    end

    local box = data.Box
    box.Position = UDim2.new(0, left, 0, top)
    box.Size = UDim2.new(0, w, 0, h)
    box.Visible = ESP.Drawing.Boxes.Full.Enabled

    if ESP.Drawing.Boxes.Filled.Enabled then
        SetBackgroundColor(box, Color3.fromRGB(255, 255, 255))
        box.BackgroundTransparency = ESP.Drawing.Boxes.GradientFill
            and ESP.Drawing.Boxes.Filled.Transparency
            or 1
        box.BorderSizePixel = 1
    else
        box.BackgroundTransparency = 1
        box.BorderSizePixel = 0
    end

    if box.Visible then
        local rotation = ESP.Drawing.Boxes.Animate and RotationAngle or -45

        if data.Gradient1.Rotation ~= rotation then
            data.Gradient1.Rotation = rotation
        end

        if data.Gradient2.Rotation ~= rotation then
            data.Gradient2.Rotation = rotation
        end
    end

    local maxHealth = math.max(humanoid.MaxHealth, 1)
    local health = math.clamp(humanoid.Health / maxHealth, 0, 1)
    local healthEnabled = ESP.Drawing.Healthbar.Enabled
    local healthbar = data.Healthbar
    local behindHealthbar = data.BehindHealthbar

    healthbar.Visible = healthEnabled
    behindHealthbar.Visible = healthEnabled

    if healthEnabled then
        healthbar.Position = UDim2.new(
            0,
            left - 6,
            0,
            top + h * (1 - health)
        )
        healthbar.Size = UDim2.new(
            0,
            ESP.Drawing.Healthbar.Width,
            0,
            h * health
        )

        behindHealthbar.Position = UDim2.new(0, left - 6, 0, top)
        behindHealthbar.Size = UDim2.new(
            0,
            ESP.Drawing.Healthbar.Width,
            0,
            h
        )

        local healthColor = isKiller
            and ESP.Drawing.Healthbar.KillerDefaultColor
            or ESP.Drawing.Healthbar.SurvivorDefaultColor

        SetBackgroundColor(healthbar, healthColor)
    end

    local healthText = data.HealthText
    local showHealthText = ESP.Drawing.Healthbar.HealthText
        and humanoid.Health < humanoid.MaxHealth

    healthText.Visible = showHealthText

    if showHealthText then
        healthText.Position = UDim2.new(
            0,
            left - 6,
            0,
            top + h * (1 - health) + 3
        )
        SetText(healthText, tostring(math.floor(health * 100)))
        SetTextColor(
            healthText,
            isKiller and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 0)
        )
    end

    local roleName = GetRoleName(character)
    local skinName = GetSkinName(character)
    local shouldShowRole = (isKiller and ESP.Drawing.Names.KillerShow)
        or (isSurvivor and ESP.Drawing.Names.SurvivorShow)
    local roleLabel = data.RoleName

    roleLabel.Visible = roleName ~= "" and shouldShowRole

    if roleLabel.Visible then
        local roleText = roleName

        if ESP.Drawing.Names.ShowSkin and skinName ~= "" then
            roleText = string.format("%s | %s", roleName, skinName)
        end

        SetText(roleLabel, roleText)
        SetTextColor(
            roleLabel,
            isKiller and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 255)
        )
    end

    local statusLabel = data.StatusLabel
    local statusText = ""

    if ESP.Drawing.StatusLabel.Enabled and isKiller then
        local invincible = character:GetAttribute("Invincible")
        local stunnedDisabled = character:GetAttribute("StunnedDisabled")
        local hasInvincible = invincible == 1 or invincible == true
        local hasStunnedDisabled = stunnedDisabled == 1 or stunnedDisabled == true

        if hasInvincible then
            statusText = ESP.Drawing.StatusLabel.InvincibleText
        end

        if hasStunnedDisabled then
            local stunnedText = ESP.Drawing.StatusLabel.StunnedDisabledText
            statusText = statusText ~= "" and (statusText .. " " .. stunnedText) or stunnedText
        end
    end

    statusLabel.Visible = statusText ~= ""

    if statusLabel.Visible then
        SetText(statusLabel, statusText)
        SetTextColor(statusLabel, ESP.Drawing.StatusLabel.RGB)
    end

    local shouldShowName = ESP.Drawing.Names.Enabled
        and ESP.Drawing.Names.ShowUsername
        and shouldShowRole
    local nameLabel = data.Name

    nameLabel.Visible = shouldShowName

    if shouldShowName then
        local roleTag = isKiller and "K" or "S"
        local roleColor = isKiller
            and Color3.fromRGB(255, 0, 0)
            or Color3.fromRGB(0, 255, 255)

        SetText(nameLabel, string.format(
            '(<font color="rgb(%d, %d, %d)">%s</font>) %s',
            roleColor.R * 255,
            roleColor.G * 255,
            roleColor.B * 255,
            roleTag,
            plr.Name
        ))
    end

    local distanceLabel = data.Distance
    distanceLabel.Visible = ESP.Drawing.Distances.Enabled

    if distanceLabel.Visible then
        SetText(distanceLabel, string.format("%d meters", math.floor(distance)))
        SetTextColor(distanceLabel, ESP.Drawing.Distances.RGB)
    end

    LayoutTextLabels(
        roleLabel,
        statusLabel,
        nameLabel,
        distanceLabel,
        position.X,
        top,
        bottom
    )

    ApplyDistanceFade(data, distance)
end

local function RenderESP()
    if not Euphoria.Running or not ScreenGui then
        return
    end

    local currentCamera = Workspace.CurrentCamera

    if not currentCamera then
        for _, data in pairs(Euphoria.PlayerData) do
            HideESP(data)
        end
        return
    end

    Cam = currentCamera

    local now = tick()
    local deltaTime = math.max(now - Tick, 0)
    Tick = now

    if ESP.Drawing.Boxes.Animate then
        RotationAngle = (RotationAngle
            + deltaTime
            * ESP.Drawing.Boxes.RotationSpeed
            * math.cos(math.pi / 4 * now - math.pi / 2)) % 360
    end

    for _, data in pairs(Euphoria.PlayerData) do
        RenderPlayer(data, now)
    end
end

local function RemovePlayerESP(plr)
    local data = Euphoria.PlayerData[plr]

    if not data then
        return
    end

    Euphoria.PlayerData[plr] = nil

    for _, object in ipairs(data.Objects) do
        object:Destroy()
    end
end

function EuphoriaESP.Start()
    EuphoriaESP.Stop()

    Euphoria.Running = true
    Tick = tick()
    RotationAngle = -45
    RefreshRoleFolders()

    ScreenGui = Functions.Create("ScreenGui", {
        Parent = CoreGui,
        Name = "ESPHolder",
        ResetOnSpawn = false
    })

    Euphoria.FakeNoliThread = task.spawn(function()
        while Euphoria.Running and ScreenGui do
            UpdateFakeNolis()
            task.wait(0.5)
        end
    end)

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= lplayer then
            CreateESPForPlayer(player)
        end
    end

    Euphoria.PlayerAdded = Players.PlayerAdded:Connect(function(player)
        if Euphoria.Running and player ~= lplayer then
            CreateESPForPlayer(player)
        end
    end)

    Euphoria.PlayerRemoving = Players.PlayerRemoving:Connect(RemovePlayerESP)
    Euphoria.RenderStepped = RunService.RenderStepped:Connect(RenderESP)
end

function EuphoriaESP.Stop()
    Euphoria.Running = false

    if Euphoria.PlayerAdded then
        Euphoria.PlayerAdded:Disconnect()
        Euphoria.PlayerAdded = nil
    end

    if Euphoria.PlayerRemoving then
        Euphoria.PlayerRemoving:Disconnect()
        Euphoria.PlayerRemoving = nil
    end

    if Euphoria.RenderStepped then
        Euphoria.RenderStepped:Disconnect()
        Euphoria.RenderStepped = nil
    end

    table.clear(Euphoria.PlayerData)
    Euphoria.FakeNoliThread = nil

    if ScreenGui then
        ScreenGui:Destroy()
        ScreenGui = nil
    end
end

function EuphoriaESP.GetSettings()
    return ESP
end

return EuphoriaESP
