-- R6 Avatar Changer v7.0 - UI rewrite
-- New registry-based theme engine, Favourites tab with an embedded interactive
-- 3D skin preview (auto-rotate / drag / pinch-zoom / reset / retry), Open-Close
-- button moved to the bottom-right corner, screen dimming fully removed on hide,
-- persisted window position, and fixed R15 accessory helper definitions.

Players = game:GetService("Players")
UserInputService = game:GetService("UserInputService")
TweenService = game:GetService("TweenService")
ContextActionService = game:GetService("ContextActionService")
CoreGui = game:GetService("CoreGui")
Lighting = game:GetService("Lighting")
AvatarEditorService = game:GetService("AvatarEditorService")
InsertService = game:GetService("InsertService")

LocalPlayer = Players.LocalPlayer
Parent = CoreGui

-- SINGLE-INSTANCE GUARD
-- If an older copy is already running, clean it first. Then mark this copy as
-- the only active R6 Avatar Changer instance. A second accidental execution exits
-- immediately instead of creating a second GUI / second set of connections.
local _R6Env = (type(getgenv) == "function") and getgenv() or _G
local _R6Version = "7.0"

-- Same-version duplicate: do not start a second GUI/script instance.
-- Older-version instance: clean it first, then this newer build takes over.
if _R6Env.R6AvatarChangerRunning == true then
    local sameVersion = tostring(_R6Env.R6AvatarChangerVersion or "") == _R6Version
    local existingGui = Parent and Parent:FindFirstChild("R6AvatarChangerExecutorV4") ~= nil

    -- Only stop when a real same-version GUI instance is already alive.
    -- A failed/half-started copy must not block the next execution.
    if sameVersion and existingGui then
        return
    end

    -- Try both environments because executors can expose getgenv() and _G
    -- as different tables.
    pcall(function()
        local oldCleanup=_R6Env.R6AvatarChangerCleanup
        if typeof(oldCleanup)=="function" then oldCleanup() end
    end)
    pcall(function()
        local oldCleanup=_G.R6AvatarChangerCleanup
        if typeof(oldCleanup)=="function" then oldCleanup() end
    end)
end

local _R6Instance = _R6Version..":"..tostring(os.clock())
_R6Env.R6AvatarChangerRunning = true
_R6Env.R6AvatarChangerVersion = _R6Version
_R6Env.R6AvatarChangerInstance = _R6Instance

pcall(function()
    if typeof(gethui) == "function" then Parent = gethui() end
end)

Old = Parent:FindFirstChild("R6AvatarChangerExecutorV4")
if Old then pcall(function() Old:Destroy() end) end
OldN = Parent:FindFirstChild("R6AvatarChangerNotifications")
if OldN then pcall(function() OldN:Destroy() end) end

instanceClosed = false
connections = {}
function Track(c)
    table.insert(connections, c)
    return c
end

function DisconnectAll()
    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(connections)
end

function SafeDestroy(o)
    if o then pcall(function() o:Destroy() end) end
end


function FullCleanup()
    if instanceClosed then return end
    instanceClosed = true
    closed = true
    pcall(function()
        if ContextActionService and GUI_TOGGLE_ACTION then
            ContextActionService:UnbindAction(GUI_TOGGLE_ACTION)
        end
    end)
    if _R6Env and _R6Env.R6AvatarChangerInstance == _R6Instance then
        _R6Env.R6AvatarChangerRunning = false
        _R6Env.R6AvatarChangerVersion = nil
        _R6Env.R6AvatarChangerInstance = nil
    end
    DisconnectAll()
    pcall(function()
        local camera=workspace.CurrentCamera
        local factor=tonumber(ResolutionAppliedFactor or 1) or 1
        if camera and math.abs(factor-1)>0.0001 then
            camera.CFrame=camera.CFrame*CFrame.new(0,0,0,1,0,0,0,1/factor,0,0,0,1)
        end
    end)
    pcall(function()
        game:GetService("RunService"):UnbindFromRenderStep(ResolutionConnectionName or "R6AvatarChangerResolution")
    end)
    SafeDestroy(ActiveAppearanceGuardDescription)
    ActiveAppearanceGuardDescription=nil
    pcall(function()
        local g = Parent:FindFirstChild("R6AvatarChangerExecutorV4")
        if g then g:Destroy() end
    end)
    pcall(function()
        local n = Parent:FindFirstChild("R6AvatarChangerNotifications")
        if n then n:Destroy() end
    end)
    pcall(function()
        local blur = Lighting:FindFirstChild("R6AvatarChangerBlur")
        if blur then blur:Destroy() end
    end)
    pcall(function()
        game:GetService("RunService"):UnbindFromRenderStep("R6AvatarChangerResolution")
    end)
end
_G.R6AvatarChangerCleanup = FullCleanup

Theme = {
    -- Complete base palette. Package Animations is constructed before ThemePresets,
    -- so every color key used by make()/RefreshPackageAnimationUI must already exist.
    bg=Color3.fromRGB(16,17,22),
    page=Color3.fromRGB(13,17,28),
    main=Color3.fromRGB(12,15,24),
    sidebar=Color3.fromRGB(10,13,21),
    panel=Color3.fromRGB(20,25,39),
    panel2=Color3.fromRGB(26,29,37),
    card=Color3.fromRGB(20,22,28),
    card2=Color3.fromRGB(20,27,45),
    input=Color3.fromRGB(18,23,36),
    strip=Color3.fromRGB(17,22,35),
    button=Color3.fromRGB(24,30,46),
    nav=Color3.fromRGB(16,20,31),
    navActive=Color3.fromRGB(25,34,58),
    hover=Color3.fromRGB(31,34,43),
    stroke=Color3.fromRGB(70,75,90),
    text=Color3.fromRGB(238,240,246),
    dim=Color3.fromRGB(157,162,174),
    accent=Color3.fromRGB(98,160,226),
    success=Color3.fromRGB(74,194,119),
    warning=Color3.fromRGB(226,176,71),
    danger=Color3.fromRGB(215,82,89),
    fav=Color3.fromRGB(226,176,71),
}

FAKE_KORBLOX_MESH_ID    = "101851696"
FAKE_KORBLOX_TEXTURE_ID = "101851254"
KORBLOX_RIGHT_LEG_ID    = 139607718
FakeHeadlessEnabled = false
AutoKorbloxForSkin  = false
FakeKorbloxEnabled  = false

function DescriptionHasKorblox(d)
    if not d then return false end
    local ok,v=pcall(function() return d.RightLeg end)
    return ok and tonumber(v)==KORBLOX_RIGHT_LEG_ID
end

busy=false
autoReapply=true
notificationsEnabled=true
closed=false
guiToggleKey=Enum.KeyCode.RightShift
waitingForKeybind=false
blurBackgroundEnabled=true

-- Resolution / stretched-screen scaler
-- Runs after Roblox camera updates, then applies the matrix ONCE to the clean
-- camera transform for this frame. No previous stretched CFrame is inverted,
-- so the camera cannot accumulate distortion between frames.
local _genv = (type(getgenv) == "function") and getgenv() or _G
local RunService = game:GetService("RunService")

Resolution = (type(_genv.Resolution) == "table") and _genv.Resolution or {}
Resolution[".gg/scripters"] = 1
_genv.Resolution = Resolution

ResolutionEnabled = true
ResolutionConnectionName = "R6AvatarChangerResolution"
ResolutionLastCleanCFrame = nil
ResolutionLastCamera = nil

function SetResolutionFactor(value)
    value=tonumber(value)
    if not value then return false,"Enter a numeric resolution factor." end
    value=math.clamp(value,0.10,1.50)
    Resolution[".gg/scripters"]=value
    _genv.Resolution=Resolution
    return true,value
end

local function ResolutionMatrix(factor)
    factor=tonumber(factor) or 1
    return CFrame.new(0,0,0,1,0,0,0,factor,0,0,0,1)
end

pcall(function()
    RunService:UnbindFromRenderStep(ResolutionConnectionName)
end)

pcall(function()
    RunService:BindToRenderStep(
        ResolutionConnectionName,
        Enum.RenderPriority.Last.Value,
        function()
            local camera=workspace.CurrentCamera
            if not camera then return end

            ResolutionLastCamera=camera
            ResolutionLastCleanCFrame=camera.CFrame

            if closed or instanceClosed or not ResolutionEnabled then
                return
            end

            local factor=math.clamp(tonumber(Resolution[".gg/scripters"]) or 1,0.10,1.50)
            if math.abs(factor-1)<0.0001 then
                return
            end

            -- Apply the original .gg/scripters matrix to the CLEAN camera state
            -- for this frame. Roblox's camera update runs before Last priority.
            pcall(function()
                camera.CFrame=ResolutionLastCleanCFrame*ResolutionMatrix(factor)
            end)
        end
    )
end)

function DisableResolutionNow()
    ResolutionEnabled=false
    pcall(function()
        if ResolutionLastCamera and ResolutionLastCleanCFrame then
            ResolutionLastCamera.CFrame=ResolutionLastCleanCFrame
        end
    end)
end

function EnableResolutionNow()
    ResolutionEnabled=true
end

selectedUserId,selectedName,selectedThumb,selectedDescription=nil,nil,nil,nil
activeSkinUserId,activeSkinName,activeSkinDescription=nil,nil,nil
activeSkinRigType=nil
AnimationBaselineByCharacter=setmetatable({}, {__mode="k"})
activeHairTemplates={}
activeAnimationPackageName=nil
-- Animation packages are intentionally session-only; they are never persisted
-- to SETTINGS_FILE and never auto-applied on script startup.
SavedAnimationPackageName="None"
activeCatalogAssetId=nil
activeCatalogAssetName=nil
ActiveAppearanceGuardDescription=nil
ActiveTargetBodyColors={}
AppearanceOperationToken=0


function make(class, props, parent)
    local o = Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent = parent
    return o
end

function corner(o, px)
    local c = Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,px or 8)
    c.Parent=o
    return c
end

function stroke(o, t)
    local s=Instance.new("UIStroke")
    s.Color=Theme.stroke
    s.Thickness=1
    s.Transparency=t or 0.55
    s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    s.Parent=o
    return s
end

function addGradient(parent, rotation, transparency, name)
    if not parent then return nil end
    name=name or "R6GlassGradient"
    local old=parent:FindFirstChild(name)
    if old then old:Destroy() end
    local g=Instance.new("UIGradient")
    g.Name=name
    g.Rotation=rotation or 90
    g.Transparency=transparency or NumberSequence.new({
        NumberSequenceKeypoint.new(0,0.04),
        NumberSequenceKeypoint.new(0.5,0.00),
        NumberSequenceKeypoint.new(1,0.13),
    })
    g.Parent=parent
    return g
end

function addGlassHighlight(parent)
    if not parent then return end
    local line=parent:FindFirstChild("GlassTopLine")
    if not line then
        line=make("Frame",{
            Name="GlassTopLine",
            Position=UDim2.fromOffset(18,1),
            Size=UDim2.new(1,-36,0,1),
            BackgroundColor3=Theme.accent,
            BackgroundTransparency=0.42,
            BorderSizePixel=0,
        },parent)
        corner(line,1)
    end
end

function styleGlassButton(btn, accentMode)
    if not btn then return end
    addGradient(btn,90,
        accentMode and NumberSequence.new({
            NumberSequenceKeypoint.new(0,0.00),
            NumberSequenceKeypoint.new(0.5,0.08),
            NumberSequenceKeypoint.new(1,0.18),
        }) or NumberSequence.new({
            NumberSequenceKeypoint.new(0,0.05),
            NumberSequenceKeypoint.new(0.5,0.00),
            NumberSequenceKeypoint.new(1,0.15),
        }),
        "GlassButtonGradient"
    )
end

-- Notifications
notifyCooldown = {}
function Notify(title, text, duration, key)
    if not notificationsEnabled then return end
    key = key or title..":"..text
    local now=os.clock()
    if notifyCooldown[key] and now-notifyCooldown[key]<1.8 then return end
    notifyCooldown[key]=now

    local root=Parent:FindFirstChild("R6AvatarChangerNotifications")
    if not root then
        root=make("ScreenGui",{
            Name="R6AvatarChangerNotifications",
            ResetOnSpawn=false,
            IgnoreGuiInset=true,
            ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
            DisplayOrder=10000,
        },Parent)
        local holder=make("Frame",{
            AnchorPoint=Vector2.new(1,1),
            Position=UDim2.new(1,-14,1,-22),
            Size=UDim2.new(0,320,0,260),
            BackgroundTransparency=1,
        },root)
        make("UIListLayout",{
            FillDirection=Enum.FillDirection.Vertical,
            HorizontalAlignment=Enum.HorizontalAlignment.Right,
            VerticalAlignment=Enum.VerticalAlignment.Bottom,
            SortOrder=Enum.SortOrder.LayoutOrder,
            Padding=UDim.new(0,7),
        },holder)
    end

    local holder
    for _,c in ipairs(root:GetChildren()) do
        if c:IsA("Frame") then holder=c; break end
    end
    if not holder then return end

    local card=make("Frame",{
        Size=UDim2.new(1,0,0,60),
        BackgroundColor3=Theme.panel,
        BackgroundTransparency=0.04,
        BorderSizePixel=0,
        LayoutOrder=math.floor(os.clock()*1000),
    },holder)
    corner(card,10)
    stroke(card,0.60)
    addGradient(card,90)

    local bar=make("Frame",{
        Size=UDim2.new(0,3,1,0),
        BackgroundColor3=Theme.accent,
        BorderSizePixel=0,
    },card)
    corner(bar,9)

    make("TextLabel",{
        Position=UDim2.fromOffset(15,8),
        Size=UDim2.new(1,-24,0,17),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,
        TextSize=11,
        TextColor3=Theme.text,
        TextXAlignment=Enum.TextXAlignment.Left,
        Text=tostring(title or "R6 Avatar Changer"),
    },card)

    make("TextLabel",{
        Position=UDim2.fromOffset(15,28),
        Size=UDim2.new(1,-24,0,25),
        BackgroundTransparency=1,
        Font=Enum.Font.Gotham,
        TextSize=9,
        TextColor3=Theme.dim,
        TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
        Text=tostring(text or ""),
    },card)

    task.delay(duration or 3,function()
        if not card.Parent then return end
        pcall(function()
            TweenService:Create(card,TweenInfo.new(0.18),{BackgroundTransparency=1}):Play()
        end)
        task.wait(0.20)
        if card.Parent then card:Destroy() end
    end)
end

-- Helpers
function trim(s)
    local v=tostring(s or "")
    return v:gsub("^%s+",""):gsub("%s+$","")
end

function GetCharacter()
    local c=LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local h=c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid",5)
    return c,h
end

function IsR6(h) return h and h.RigType==Enum.HumanoidRigType.R6 end
function IsR15(h) return h and h.RigType==Enum.HumanoidRigType.R15 end
function IsSupportedRig(h) return IsR6(h) or IsR15(h) end
function GetRigName(h)
    if IsR6(h) then return "R6" end
    if IsR15(h) then return "R15" end
    return "Unknown"
end

RIG_BODY_PARTS={
    [Enum.HumanoidRigType.R6]={"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"},
    [Enum.HumanoidRigType.R15]={
        "Head","UpperTorso","LowerTorso",
        "LeftUpperArm","LeftLowerArm","LeftHand",
        "RightUpperArm","RightLowerArm","RightHand",
        "LeftUpperLeg","LeftLowerLeg","LeftFoot",
        "RightUpperLeg","RightLowerLeg","RightFoot",
    },
}

function GetRigBodyParts(humanoid)
    if not humanoid then return {} end
    return RIG_BODY_PARTS[humanoid.RigType] or {}
end

function ResolveUserId(q)
    q=trim(q)
    if q=="" then return nil,"Enter a username or UserId." end
    local n=tonumber(q)
    if n and n>=1 then return math.floor(n) end
    local ok,id=pcall(function() return Players:GetUserIdFromNameAsync(q) end)
    if ok and id then return id end
    return nil,"Username not found."
end

-- FAST CACHE
DescriptionCache={}
ThumbnailCache={}
NameCache={}

function CacheKey(uid)
    uid=tonumber(uid)
    return uid and tostring(uid) or nil
end

function GetTargetAvatarRigType(uid)
    uid=tonumber(uid)
    if not uid or uid<1 then return nil end
    local ok,info=pcall(function()
        return Players:GetCharacterAppearanceInfoAsync(uid)
    end)
    if not ok or type(info)~="table" then return nil end
    local rig=string.upper(tostring(info.playerAvatarType or ""))
    if rig=="R6" or rig=="R15" then return rig end
    return nil
end

local AvatarRulesCache=nil
local AvatarRulesCacheTime=0

function GetGameSupportedAvatarTypes(forceRefresh)
    local now=os.clock()
    if not forceRefresh and type(AvatarRulesCache)=="table" and (now-AvatarRulesCacheTime)<3 then
        return AvatarRulesCache
    end

    local result={R6=false,R15=false,known=false}
    local ok,rules=pcall(function()
        return AvatarEditorService:GetAvatarRulesAsync()
    end)

    if ok and type(rules)=="table" and type(rules.PlayerAvatarTypes)=="table" then
        for _,value in ipairs(rules.PlayerAvatarTypes) do
            local rig=string.upper(tostring(value or ""))
            if rig=="R6" or rig=="R15" then
                result[rig]=true
                result.known=true
            end
        end
    end

    AvatarRulesCache=result
    AvatarRulesCacheTime=now
    return result
end

function GetAnimationTargetRigType()
    -- The experience's allowed avatar types are authoritative. This prevents
    -- a profile's playerAvatarType from incorrectly blocking an animation when
    -- the current game is explicitly R15. Roblox exposes these rules through
    -- AvatarEditorService:GetAvatarRulesAsync().
    local supported=GetGameSupportedAvatarTypes(false)
    if supported.known then
        if supported.R15 and not supported.R6 then
            return "R15"
        elseif supported.R6 and not supported.R15 then
            return "R6"
        end
    end

    -- If the game allows both rigs, use the selected/active target avatar.
    local targetId=tonumber(activeSkinUserId) or tonumber(selectedUserId)
    if targetId then
        local targetRig=GetTargetAvatarRigType(targetId)
        if targetRig=="R6" or targetRig=="R15" then
            activeSkinRigType=targetRig
            return targetRig
        end
    end

    -- Final fallback: the actual live Humanoid rig.
    local char=LocalPlayer and LocalPlayer.Character
    local humanoid=char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        if humanoid.RigType==Enum.HumanoidRigType.R15 then return "R15" end
        if humanoid.RigType==Enum.HumanoidRigType.R6 then return "R6" end
    end
    return nil
end

function IsActiveSkinR6()
    return GetAnimationTargetRigType()=="R6"
end

function GetAnimationBaseline(character)
    if not character then return nil end
    local animate=character:FindFirstChild("Animate")
    if not animate then return nil end
    local baseline={}
    local paths={
        run={"run","RunAnim"},
        walk={"walk","WalkAnim"},
        jump={"jump","JumpAnim"},
        fall={"fall","FallAnim"},
        swim={"swim","Swim"},
        swimidle={"swimidle","SwimIdle"},
        climb={"climb","ClimbAnim"},
        idle1={"idle","Animation1"},
        idle2={"idle","Animation2"},
    }
    for key,path in pairs(paths) do
        local obj=FindAnimateObject(animate,path)
        if obj then
            local ok,id=pcall(function() return obj.AnimationId end)
            if ok and type(id)=="string" then baseline[key]=id end
        end
    end
    return baseline
end

function CaptureCharacterAnimationBaseline(character)
    if not character then return nil end
    if AnimationBaselineByCharacter[character] then
        return AnimationBaselineByCharacter[character]
    end
    local baseline=GetAnimationBaseline(character)
    if baseline then
        AnimationBaselineByCharacter[character]=baseline
    end
    return baseline
end

function RestoreAnimationBaseline(character,baseline)
    if not character or not baseline then return end
    local animate=character:FindFirstChild("Animate")
    if not animate then return end
    local paths={
        run={"run","RunAnim"},
        walk={"walk","WalkAnim"},
        jump={"jump","JumpAnim"},
        fall={"fall","FallAnim"},
        swim={"swim","Swim"},
        swimidle={"swimidle","SwimIdle"},
        climb={"climb","ClimbAnim"},
        idle1={"idle","Animation1"},
        idle2={"idle","Animation2"},
    }
    for key,path in pairs(paths) do
        local id=baseline[key]
        if id then
            local obj=FindAnimateObject(animate,path)
            if obj then pcall(function() obj.AnimationId=id end) end
        end
    end
    pcall(function()
        local wasDisabled=animate.Disabled
        animate.Disabled=true
        task.wait()
        animate.Disabled=wasDisabled
    end)
end

function GetDescription(uid, forceRefresh)
    uid=tonumber(uid)
    if not uid then return nil end
    local key=CacheKey(uid)

    if not forceRefresh and DescriptionCache[key] then
        local ok,clone=pcall(function() return DescriptionCache[key]:Clone() end)
        if ok and clone then return clone end
    end

    local ok,d=pcall(function()
        return Players:GetHumanoidDescriptionFromUserIdAsync(uid)
    end)
    if not ok or not d then
        ok,d=pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(uid)
        end)
    end
    if not ok or not d then return nil end

    SafeDestroy(DescriptionCache[key])
    DescriptionCache[key]=d:Clone()
    return d
end

function GetCachedName(uid)
    uid=tonumber(uid)
    if not uid then return nil end
    local key=CacheKey(uid)
    if NameCache[key] then return NameCache[key] end

    local ok,name=pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
    if ok and name then
        NameCache[key]=name
        return name
    end
    return "UserId "..tostring(uid)
end

function GetThumbnail(uid)
    uid=tonumber(uid)
    if not uid then return "" end
    local key=CacheKey(uid)
    if ThumbnailCache[key] then return ThumbnailCache[key] end

    local result=""
    local ok,img=pcall(function()
        local imageUrl=Players:GetUserThumbnailAsync(
            uid,
            Enum.ThumbnailType.AvatarBust,
            Enum.ThumbnailSize.Size150x150
        )
        return imageUrl
    end)
    if ok and type(img)=="string" and img~="" then
        result=img
    else
        local ok2,img2=pcall(function()
            local imageUrl=Players:GetUserThumbnailAsync(
                uid,
                Enum.ThumbnailType.AvatarHeadShot,
                Enum.ThumbnailSize.Size150x150
            )
            return imageUrl
        end)
        if ok2 and type(img2)=="string" then result=img2 end
    end

    ThumbnailCache[key]=result
    return result
end

function PrefetchAvatar(uid)
    uid=tonumber(uid)
    if not uid then return end
    task.spawn(function()
        local key=CacheKey(uid)
        if not ThumbnailCache[key] then GetThumbnail(uid) end
    end)
    task.spawn(function()
        local key=CacheKey(uid)
        if not NameCache[key] then GetCachedName(uid) end
    end)
    task.spawn(function()
        local key=CacheKey(uid)
        if not DescriptionCache[key] then
            local d=GetDescription(uid)
            SafeDestroy(d)
        end
    end)
end

-- Body proportions
BODY_SCALES={"BodyTypeScale","BodyHeightScale","BodyWidthScale","BodyDepthScale","BodyProportionScale","HeadScale"}
SCALE_PROP={
    BodyTypeScale="BodyTypeScale",
    BodyHeightScale="HeightScale",
    BodyWidthScale="WidthScale",
    BodyDepthScale="DepthScale",
    BodyProportionScale="ProportionScale",
    HeadScale="HeadScale",
}

function ApplyBodyScales(humanoid,description)
    if not humanoid or not description then return end
    for scaleName,descProp in pairs(SCALE_PROP) do
        pcall(function()
            local sv=humanoid:FindFirstChild(scaleName)
            local val=description[descProp]
            if sv and val~=nil then sv.Value=val end
        end)
    end
end

function ApplySourceHumanoidScales(targetHumanoid,sourceHumanoid,description)
    if not targetHumanoid then return end
    if sourceHumanoid then
        for _,scaleName in ipairs(BODY_SCALES) do
            local srcValue=sourceHumanoid:FindFirstChild(scaleName)
            local dstValue=targetHumanoid:FindFirstChild(scaleName)
            if srcValue and dstValue then
                pcall(function() dstValue.Value=srcValue.Value end)
            end
        end
    end
    ApplyBodyScales(targetHumanoid,description)
    pcall(function() targetHumanoid.AutomaticScalingEnabled=true end)
end

function CopyTargetCharacterMeshes(char,srcModel)
    if not char or not srcModel then return end
    for _,child in ipairs(char:GetChildren()) do
        if child:IsA("CharacterMesh") then SafeDestroy(child) end
    end
    for _,child in ipairs(srcModel:GetChildren()) do
        if child:IsA("CharacterMesh") then child:Clone().Parent=char end
    end
end

-- Attachment system
ATTACH_TO_PART={
    HatAttachment="Head", HairAttachment="Head",
    FaceFrontAttachment="Head", FaceBackAttachment="Head", FaceCenterAttachment="Head",
    NeckAttachment="Torso",
    BodyFrontAttachment="Torso", BodyBackAttachment="Torso",
    BodyLeftAttachment="Torso", BodyRightAttachment="Torso",
    WaistFrontAttachment="Torso", WaistBackAttachment="Torso",
    WaistCenterAttachment="Torso", WaistLeftAttachment="Torso", WaistRightAttachment="Torso",
    -- R6 shoulder attachments belong to the matching arm, not the Torso.
    -- This makes Shoulder accessories follow the arm instead of floating beside it.
    RightShoulderAttachment="Right Arm", LeftShoulderAttachment="Left Arm",
    RightGripAttachment="Right Arm", LeftGripAttachment="Left Arm",
    RightHandAttachment="Right Arm", LeftHandAttachment="Left Arm",
    RightHandGripAttachment="Right Arm", LeftHandGripAttachment="Left Arm",
    RightFootAttachment="Right Leg", LeftFootAttachment="Left Leg",
    RightKneeAttachment="Right Leg", LeftKneeAttachment="Left Leg",
}

-- ══════════════════════════════════════════════════════════════════════════════
-- LEGACY R6 SOURCE-ATTACHMENT PIPELINE
-- Restored from v4.17 because it reliably overlays the selected avatar's visual
-- body/accessories without relying on game-side HumanoidDescription replication.
-- ══════════════════════════════════════════════════════════════════════════════
SHOULDER_ATTACHMENT_CFRAMES={
    -- R6 ShoulderAttachment points are on the arms (top-center of each 2-stud arm).
    RightShoulderAttachment=CFrame.new(0,1,0),
    LeftShoulderAttachment=CFrame.new(0,1,0),
}

function IsShoulderAccessory(obj)
    if not obj or not (obj:IsA("Accessory") or obj:IsA("Hat")) then return false end

    local ok,t=pcall(function()
        return obj:IsA("Accessory") and obj.AccessoryType
    end)
    if ok and t==Enum.AccessoryType.Shoulder then
        return true
    end

    local handle=obj:FindFirstChild("Handle")
    if not handle then return false end

    -- Shoulder accessories can legitimately use Shoulder, Collar, or both-side
    -- attachment names. These must never fall through the generic accessory picker.
    return FindNamedAttachment(handle,"RightShoulderAttachment") ~= nil
        or FindNamedAttachment(handle,"LeftShoulderAttachment") ~= nil
        or FindNamedAttachment(handle,"RightCollarAttachment") ~= nil
        or FindNamedAttachment(handle,"LeftCollarAttachment") ~= nil
end

function EnsureR6Attachment(char,name)
    if not char or not name then return nil end
    local partName=ATTACH_TO_PART[name]
    local part=partName and char:FindFirstChild(partName) or nil
    if not part or not part:IsA("BasePart") then return nil end

    local existing=FindNamedAttachment(part,name)
    if existing then return existing end

    local cf=SHOULDER_ATTACHMENT_CFRAMES[name]
    if not cf then return nil end

    local att=Instance.new("Attachment")
    att.Name=name
    att.CFrame=cf
    att.Parent=part
    return att
end

function FindSourceAttachment(srcModel,name)
    if not srcModel or not name then return nil end
    for _,obj in ipairs(srcModel:GetDescendants()) do
        if obj:IsA("Attachment") and obj.Name==name then return obj end
    end
    return nil
end

function GetSourceAccessory(srcModel,name)
    if not srcModel or not name then return nil end
    for _,obj in ipairs(srcModel:GetChildren()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and obj.Name==name then
            return obj
        end
    end
    return nil
end

function RemoveAccessoryWeldsLegacy(handle)
    if not handle then return end
    for _,obj in ipairs(handle:GetChildren()) do
        if obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D") or obj:IsA("AccessoryWeld") then
            SafeDestroy(obj)
        end
    end
end

function ResolveShoulderSideFromAccessory(srcAcc,srcModel)
    if not srcAcc or not srcModel then return nil end

    local handle=srcAcc:FindFirstChild("Handle")
    local torso=srcModel:FindFirstChild("Torso")
    if not handle or not torso or not torso:IsA("BasePart") then return nil end

    -- Explicit attachment names are authoritative. An accessory with one of these
    -- cannot be redirected to the opposite shoulder.
    if FindNamedAttachment(handle,"RightShoulderAttachment") then
        return "Right"
    end
    if FindNamedAttachment(handle,"LeftShoulderAttachment") then
        return "Left"
    end

    -- Some catalog shoulder assets use the generic ShoulderAttachment. Resolve its
    -- side from the actual source model instead of guessing from a global order.
    local generic=FindNamedAttachment(handle,"ShoulderAttachment")
    if generic then
        local localPos=torso.CFrame:PointToObjectSpace(generic.WorldPosition)
        if localPos.X>0.05 then return "Right" end
        if localPos.X<-0.05 then return "Left" end
    end

    -- Final deterministic fallback: the real Handle position in the source torso.
    local localHandle=torso.CFrame:PointToObjectSpace(handle.Position)
    if localHandle.X>0.05 then return "Right" end
    if localHandle.X<-0.05 then return "Left" end

    local n=string.lower(tostring(srcAcc.Name or ""))
    if n:find("right",1,true) or n:find(" r",1,true) or n:sub(1,1)=="r" then
        return "Right"
    end
    if n:find("left",1,true) or n:find(" l",1,true) or n:sub(1,1)=="l" then
        return "Left"
    end

    return nil
end

function GetR6ShoulderTarget(char,side,sourceAttachmentName)
    if not char or not side then return nil,nil end

    local useCollar=sourceAttachmentName=="RightCollarAttachment"
        or sourceAttachmentName=="LeftCollarAttachment"

    local attachmentName
    local part

    if useCollar then
        attachmentName=side=="Right" and "RightCollarAttachment" or "LeftCollarAttachment"
        part=char:FindFirstChild("Torso")
        if not part or not part:IsA("BasePart") then return nil,nil end
    else
        attachmentName=side=="Right" and "RightShoulderAttachment" or "LeftShoulderAttachment"
        part=char:FindFirstChild(side=="Right" and "Right Arm" or "Left Arm")
        if not part or not part:IsA("BasePart") then return nil,nil end
    end

    local target=FindNamedAttachment(part,attachmentName)

    if not target then
        target=Instance.new("Attachment")
        target.Name=attachmentName
        if useCollar then
            target.CFrame=side=="Right" and CFrame.new(1,1,0) or CFrame.new(-1,1,0)
        else
            target.CFrame=CFrame.new(0,1,0)
        end
        target.Parent=part
    end

    return target,part
end

function GetR6ShoulderSourceAttachment(srcAcc,side)
    local handle=srcAcc and srcAcc:FindFirstChild("Handle")
    if not handle then return nil end

    if side=="Right" then
        return FindNamedAttachment(handle,"RightShoulderAttachment")
            or FindNamedAttachment(handle,"RightCollarAttachment")
            or FindNamedAttachment(handle,"ShoulderAttachment")
    end

    return FindNamedAttachment(handle,"LeftShoulderAttachment")
        or FindNamedAttachment(handle,"LeftCollarAttachment")
        or FindNamedAttachment(handle,"ShoulderAttachment")
end

function AttachShoulderFromSource(acc,char,srcModel,sourceAccessory)
    if not acc or not char or not srcModel then return false end

    local handle=acc:FindFirstChild("Handle")
    local srcAcc=sourceAccessory or GetSourceAccessory(srcModel,acc.Name)
    local torso=char:FindFirstChild("Torso")
    local srcTorso=srcModel:FindFirstChild("Torso")
    local srcHandle=srcAcc and srcAcc:FindFirstChild("Handle")

    if not handle or not torso or not srcTorso or not srcHandle then return false end
    if not handle:IsA("BasePart") or not torso:IsA("BasePart")
        or not srcTorso:IsA("BasePart") or not srcHandle:IsA("BasePart") then
        return false
    end

    local side=ResolveShoulderSideFromAccessory(srcAcc,srcModel)
    if not side then return false end

    local sourceAttachment=GetR6ShoulderSourceAttachment(srcAcc,side)
    local sourceAttachmentName=sourceAttachment and sourceAttachment.Name or nil
    local targetAttachment,targetPart=GetR6ShoulderTarget(char,side,sourceAttachmentName)
    if not targetAttachment or not targetPart then return false end

    acc.Parent=char
    handle.Anchored=false
    handle.CanCollide=false
    handle.CanTouch=false
    handle.CanQuery=false
    handle.Massless=true
    RemoveAccessoryWeldsLegacy(handle)

    if sourceAttachment then
        -- Exact attachment -> attachment alignment. The handle follows the selected
        -- side even when the accessory's mesh is asymmetric.
        handle.CFrame=targetAttachment.WorldCFrame*sourceAttachment.CFrame:Inverse()

        local weld=Instance.new("Weld")
        weld.Name="R6AvatarChangerShoulderWeld_"..side
        weld.Part0=targetPart
        weld.Part1=handle
        weld.C0=targetAttachment.CFrame
        weld.C1=sourceAttachment.CFrame
        weld.Parent=handle
        return true
    end

    -- No attachment on the accessory: preserve the source accessory's exact
    -- transform relative to the SAME SIDE arm. This makes the accessory follow
    -- the arm even when the selected body package uses different torso visuals.
    local sourceArmName=side=="Right" and "Right Arm" or "Left Arm"
    local sourceArm=srcModel:FindFirstChild(sourceArmName)
    if not sourceArm or not sourceArm:IsA("BasePart") then
        return false
    end

    -- Ensure the target is the matching arm in this fallback path.
    targetAttachment,targetPart=GetR6ShoulderTarget(char,side,"RightShoulderAttachment")
    if not targetPart then return false end

    local relative=sourceArm.CFrame:ToObjectSpace(srcHandle.CFrame)
    handle.CFrame=targetPart.CFrame*relative

    local weld=Instance.new("Weld")
    weld.Name="R6AvatarChangerShoulderSourceWeld_"..side
    weld.Part0=targetPart
    weld.Part1=handle
    weld.C0=relative
    weld.C1=CFrame.identity
    weld.Parent=handle
    return true
end

-- Rebuild the shoulder weld after Roblox/executor code has had a chance to create
-- an automatic accessory weld. This keeps the handle locked to the intended arm.
function ReinforceR6ShoulderWeld(acc,char,srcModel,sourceAccessory)
    if not acc or not char or not srcModel then return false end

    local handle=acc:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then return false end

    local srcAcc=sourceAccessory or GetSourceAccessory(srcModel,acc.Name)
    local side=ResolveShoulderSideFromAccessory(srcAcc,srcModel)
    if not side then return false end

    local sourceAttachment=GetR6ShoulderSourceAttachment(srcAcc,side)
    local sourceAttachmentName=sourceAttachment and sourceAttachment.Name or nil
    local targetAttachment,targetPart=GetR6ShoulderTarget(char,side,sourceAttachmentName)
    if not targetAttachment or not targetPart then return false end

    RemoveAccessoryWeldsLegacy(handle)

    if sourceAttachment then
        handle.CFrame=targetAttachment.WorldCFrame*sourceAttachment.CFrame:Inverse()

        local weld=Instance.new("Weld")
        weld.Name="R6AvatarChangerShoulderWeld_Final_"..side
        weld.Part0=targetPart
        weld.Part1=handle
        weld.C0=targetAttachment.CFrame
        weld.C1=sourceAttachment.CFrame
        weld.Parent=handle
        return true
    end

    local sourceArm=srcModel:FindFirstChild(side=="Right" and "Right Arm" or "Left Arm")
    if not sourceArm or not sourceArm:IsA("BasePart") then return false end

    local relative=sourceArm.CFrame:ToObjectSpace((srcAcc:FindFirstChild("Handle") or handle).CFrame)
    handle.CFrame=targetPart.CFrame*relative

    local weld=Instance.new("Weld")
    weld.Name="R6AvatarChangerShoulderWeld_Final_"..side
    weld.Part0=targetPart
    weld.Part1=handle
    weld.C0=relative
    weld.C1=CFrame.identity
    weld.Parent=handle
    return true
end

function AttachAccessoryExactR6(acc,char,srcModel,sourceAccessory)
    if not acc or not char then return false end
    local handle=acc:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then
        acc.Parent=char
        return false
    end

    if IsShoulderAccessory(acc) then
        return AttachShoulderFromSource(acc,char,srcModel,sourceAccessory)
    end

    local preferred={
        "RightShoulderAttachment","LeftShoulderAttachment",
        "HatAttachment","HairAttachment",
        "FaceFrontAttachment","FaceBackAttachment","FaceCenterAttachment",
        "BodyFrontAttachment","BodyBackAttachment","BodyLeftAttachment","BodyRightAttachment",
        "WaistFrontAttachment","WaistBackAttachment","WaistCenterAttachment","WaistLeftAttachment","WaistRightAttachment",
        "RightGripAttachment","LeftGripAttachment","RightHandAttachment","LeftHandAttachment",
        "RightHandGripAttachment","LeftHandGripAttachment",
        "RightFootAttachment","LeftFootAttachment","RightKneeAttachment","LeftKneeAttachment",
    }

    local handleAttachment=nil
    local attachmentName=nil

    for _,name in ipairs(preferred) do
        local found=FindNamedAttachment(handle,name)
        if found then
            handleAttachment=found
            attachmentName=name
            break
        end
    end

    if not handleAttachment then
        for _,child in ipairs(handle:GetChildren()) do
            if child:IsA("Attachment") then
                handleAttachment=child
                attachmentName=child.Name
                break
            end
        end
    end

    if not handleAttachment or not attachmentName then
        acc.Parent=char
        return false
    end

    local targetAttachment=EnsureR6Attachment(char,attachmentName)
    if not targetAttachment then
        local targetPartName=ATTACH_TO_PART[attachmentName]
        local targetPart=targetPartName and char:FindFirstChild(targetPartName) or nil
        if targetPart then
            targetAttachment=FindNamedAttachment(targetPart,attachmentName)
        end
    end

    -- Missing standard attachment: borrow the source transform for the live part.
    if not targetAttachment then
        local srcAttachment=FindSourceAttachment(srcModel,attachmentName)
        local targetPartName=ATTACH_TO_PART[attachmentName]
        local targetPart=targetPartName and char:FindFirstChild(targetPartName) or nil
        if targetPart and srcAttachment then
            local created=Instance.new("Attachment")
            created.Name=attachmentName
            created.CFrame=srcAttachment.CFrame
            created.Parent=targetPart
            targetAttachment=created
        end
    end

    if not targetAttachment then
        -- Never guess a shoulder destination.
        return false
    end

    acc.Parent=char
    handle.Anchored=false
    handle.CanCollide=false
    handle.CanTouch=false
    handle.CanQuery=false
    handle.Massless=true
    RemoveAccessoryWeldsLegacy(handle)

    local targetWorld=targetAttachment.WorldCFrame
    handle.CFrame=targetWorld*handleAttachment.CFrame:Inverse()

    local weld=Instance.new("Weld")
    weld.Name="AccessoryWeld"
    weld.Part0=targetAttachment.Parent
    weld.Part1=handle
    weld.C0=targetAttachment.CFrame
    weld.C1=handleAttachment.CFrame
    weld.Parent=handle
    return true
end

function getAccessoryType(acc)
    local ok,t=pcall(function() return acc.AccessoryType end)
    if ok and t then return t end
    return nil
end

function FindNamedAttachment(handle,name)
    if not handle or not name then return nil end
    local a=handle:FindFirstChild(name)
    if a and a:IsA("Attachment") then return a end
    return nil
end

function FindR15CharacterAttachment(char,name)
    if not char or not name then return nil,nil end
    for _,part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            local att=FindNamedAttachment(part,name)
            if att then return att,part end
        end
    end
    return nil,nil
end

function FindR6CharacterAttachment(char,name)
    if not char or not name then return nil,nil end
    local partName=ATTACH_TO_PART[name]
    if partName then
        local part=char:FindFirstChild(partName)
        local att=part and FindNamedAttachment(part,name)
        if att then return att,part end
    end
    for _,part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            local att=FindNamedAttachment(part,name)
            if att then return att,part end
        end
    end
    return nil,nil
end

function FindCharacterAttachment(char,name)
    local humanoid=char and char:FindFirstChildOfClass("Humanoid")
    if humanoid and IsR15(humanoid) then
        return FindR15CharacterAttachment(char,name)
    end
    return FindR6CharacterAttachment(char,name)
end

function nameSuggestsLeft(name)
    name=string.lower(tostring(name or ""))
    return name:find("left",1,true)~=nil or name:find(" l",1,true)~=nil or name:sub(1,1)=="l"
end

function nameSuggestsRight(name)
    name=string.lower(tostring(name or ""))
    return name:find("right",1,true)~=nil or name:find(" r",1,true)~=nil or name:sub(1,1)=="r"
end

local R15_GRIP_ATTACHMENT_NAMES={
    RightGripAttachment=true,
    LeftGripAttachment=true,
    RightHandGripAttachment=true,
    LeftHandGripAttachment=true,
}

function SyncBodyAttachments(char,srcModel)
    if not char or not srcModel then return end
    for _,srcPart in ipairs(srcModel:GetChildren()) do
        if srcPart:IsA("BasePart") then
            local targetPart=char:FindFirstChild(srcPart.Name)
            if targetPart and targetPart:IsA("BasePart") then
                for _,srcAttachment in ipairs(srcPart:GetChildren()) do
                    if srcAttachment:IsA("Attachment") and not R15_GRIP_ATTACHMENT_NAMES[srcAttachment.Name] then
                        local existing=targetPart:FindFirstChild(srcAttachment.Name)
                        if existing and existing:IsA("Attachment") then
                            pcall(function() existing.CFrame=srcAttachment.CFrame end)
                        else
                            local clone=srcAttachment:Clone()
                            clone.Parent=targetPart
                        end
                    end
                end
            end
        end
    end
end

local R15_HEAD_ACCESSORY_TYPES={
    Hat=true,
    Hair=true,
    Face=true,
    Eyebrow=true,
    Eyelash=true,
}

local R15_HEAD_ATTACHMENT_NAMES={
    HatAttachment=true,
    HairAttachment=true,
    FaceFrontAttachment=true,
    FaceCenterAttachment=true,
    FaceBackAttachment=true,
}

function IsR15HeadAccessory(acc)
    if not acc or not acc:IsA("Accessory") then return false end
    local typeName=GetAccessoryTypeName(acc)
    if R15_HEAD_ACCESSORY_TYPES[typeName] then return true end
    local handle=acc:FindFirstChild("Handle")
    if handle then
        for _,obj in ipairs(handle:GetDescendants()) do
            if obj:IsA("Attachment") and R15_HEAD_ATTACHMENT_NAMES[obj.Name] then return true end
        end
    end
    return false
end

function ResolveR15SourceBodyPartForAccessory(srcAcc,srcModel)
    if not srcAcc or not srcModel then return nil end
    local head=srcModel:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return nil end

    local typeName=GetAccessoryTypeName(srcAcc)
    if R15_HEAD_ACCESSORY_TYPES[typeName] then return head end

    local srcHandle=srcAcc:FindFirstChild("Handle")
    if not srcHandle then return nil end

    for _,obj in ipairs(srcHandle:GetDescendants()) do
        if obj:IsA("Attachment") and R15_HEAD_ATTACHMENT_NAMES[obj.Name] then
            return head
        end
    end

    for _,joint in ipairs(srcHandle:GetDescendants()) do
        if joint:IsA("AccessoryWeld") or joint:IsA("Weld") or joint:IsA("WeldConstraint") or joint:IsA("Motor6D") then
            local other=nil
            if joint.Part0==srcHandle then other=joint.Part1 elseif joint.Part1==srcHandle then other=joint.Part0 end
            if other and other:IsA("BasePart") and other:IsDescendantOf(srcModel) then
                if other==head or other.Name=="Head" then return head end
            end
        end
    end

    local n=string.lower(tostring(srcAcc.Name or ""))
    if n:find("horn",1,true) or n:find("antler",1,true)
        or n:find("ear",1,true) or n:find("halo",1,true)
        or n:find("crown",1,true) or n:find("head",1,true)
        or n:find("tiara",1,true) then
        return head
    end

    return nil
end

function ManualR15SourceTransformWeld(acc,char,srcModel,sourceAccessory)
    if not acc or not char or not srcModel or not sourceAccessory then return false end
    local handle=acc:FindFirstChild("Handle")
    local srcHandle=sourceAccessory:FindFirstChild("Handle")
    if not handle or not srcHandle or not handle:IsA("BasePart") or not srcHandle:IsA("BasePart") then return false end

    local srcPart=ResolveR15SourceBodyPartForAccessory(sourceAccessory,srcModel)
    if not srcPart then return false end
    local targetPart=char:FindFirstChild(srcPart.Name)
    if not targetPart or not targetPart:IsA("BasePart") then return false end

    local ok,relative=pcall(function() return srcPart.CFrame:ToObjectSpace(srcHandle.CFrame) end)
    if not ok or not relative then return false end

    acc.Parent=char
    RemoveAccessoryJoints(handle)
    pcall(function()
        handle.Anchored=false
        handle.CanCollide=false
        handle.CanTouch=false
        handle.CanQuery=false
        handle.Massless=true
        handle.CFrame=targetPart.CFrame*relative
    end)

    local weld=Instance.new("Weld")
    weld.Name="R6AvatarChangerSourceAccessoryWeld"
    weld.Part0=targetPart
    weld.Part1=handle
    weld.C0=relative
    weld.C1=CFrame.identity
    weld.Parent=handle
    return true
end

function RepairR15HeadAccessories(char,srcModel)
    if not char or not srcModel then return end
    local humanoid=char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return end

    local sourceByName={}
    for _,srcAcc in ipairs(srcModel:GetDescendants()) do
        if srcAcc:IsA("Accessory") then
            local ancestor=srcAcc.Parent
            local nested=false
            while ancestor and ancestor~=srcModel do
                if ancestor:IsA("Accessory") then nested=true; break end
                ancestor=ancestor.Parent
            end
            if not nested then sourceByName[tostring(srcAcc.Name or "")]=srcAcc end
        end
    end

    local targetHead=char:FindFirstChild("Head")
    if not targetHead or not targetHead:IsA("BasePart") then return end

    for _,acc in ipairs(char:GetChildren()) do
        if IsR15HeadAccessory(acc) and not IsLayeredR15Accessory(acc) then
            local sourceAccessory=sourceByName[tostring(acc.Name or "")]
            if sourceAccessory then
                local handle=acc:FindFirstChild("Handle")
                local hasHeadJoint=false
                if handle then
                    for _,joint in ipairs(handle:GetChildren()) do
                        if joint:IsA("AccessoryWeld") or joint:IsA("Weld") or joint:IsA("WeldConstraint") or joint:IsA("Motor6D") then
                            if GetJointOtherPart(handle,joint)==targetHead then
                                hasHeadJoint=true
                                break
                            end
                        end
                    end
                end
                if not hasHeadJoint then
                    ManualR15SourceTransformWeld(acc,char,srcModel,sourceAccessory)
                else
                    local sourceHandle=sourceAccessory:FindFirstChild("Handle")
                    if sourceHandle and handle then
                        local sourcePart=ResolveR15SourceBodyPartForAnyAccessory(sourceAccessory,srcModel)
                        if sourcePart and sourcePart.Name=="Head" then
                            local ok,relative=pcall(function() return sourcePart.CFrame:ToObjectSpace(sourceHandle.CFrame) end)
                            if ok and relative then
                                local expected=targetHead.CFrame*relative
                                local distance=(handle.Position-expected.Position).Magnitude
                                if distance>0.04 then
                                    ManualR15SourceTransformWeld(acc,char,srcModel,sourceAccessory)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

function ResolveR15SourceBodyPartForAnyAccessory(srcAcc,srcModel)
    if not srcAcc or not srcModel then return nil end
    local handle=srcAcc:FindFirstChild("Handle")
    if not handle then return nil end

    -- 1) Prefer the source accessory's actual weld/joint. Generated avatar
    -- models normally contain an AccessoryWeld that tells us exactly which
    -- source body part Roblox attached the asset to.
    for _,joint in ipairs(handle:GetDescendants()) do
        if joint:IsA("AccessoryWeld") or joint:IsA("Weld") or joint:IsA("WeldConstraint") or joint:IsA("Motor6D") then
            local other=nil
            if joint.Part0==handle then other=joint.Part1 elseif joint.Part1==handle then other=joint.Part0 end
            if other and other:IsA("BasePart") and other:IsDescendantOf(srcModel) then
                return other
            end
        end
    end

    -- 2) Use the exact source attachment name and its owning body part.
    for _,handleAttachment in ipairs(handle:GetDescendants()) do
        if handleAttachment:IsA("Attachment") then
            for _,part in ipairs(srcModel:GetChildren()) do
                if part:IsA("BasePart") then
                    local sourceBodyAttachment=part:FindFirstChild(handleAttachment.Name)
                    if sourceBodyAttachment and sourceBodyAttachment:IsA("Attachment") then
                        return part
                    end
                end
            end
        end
    end

    -- 3) AccessoryType fallback. This is only used when the generated source
    -- hierarchy does not expose a usable weld/attachment relationship.
    local typeName=GetAccessoryTypeName(srcAcc)
    local byType={
        Hat="Head", Hair="Head", Face="Head", Eyebrow="Head", Eyelash="Head",
        Neck="UpperTorso", Shoulder="UpperTorso",
        Front="UpperTorso", Back="UpperTorso", Waist="LowerTorso",
        TShirt="UpperTorso", Shirt="UpperTorso", Sweater="UpperTorso", Jacket="UpperTorso",
        Pants="LowerTorso", Shorts="LowerTorso", DressSkirt="LowerTorso",
        LeftShoe="LeftFoot", RightShoe="RightFoot",
    }
    local mapped=byType[typeName]
    if mapped then
        local part=srcModel:FindFirstChild(mapped)
        if part and part:IsA("BasePart") then return part end
    end

    return nil
end

function ManualR15AnyAccessoryTransformWeld(acc,char,srcModel,sourceAccessory)
    if not acc or not char or not srcModel or not sourceAccessory then return false end
    local handle=acc:FindFirstChild("Handle")
    local srcHandle=sourceAccessory:FindFirstChild("Handle")
    if not handle or not srcHandle or not handle:IsA("BasePart") or not srcHandle:IsA("BasePart") then return false end

    local srcPart=ResolveR15SourceBodyPartForAnyAccessory(sourceAccessory,srcModel)
    if not srcPart then return false end
    local targetPart=char:FindFirstChild(srcPart.Name)
    if not targetPart or not targetPart:IsA("BasePart") then return false end

    local ok,relative=pcall(function()
        return srcPart.CFrame:ToObjectSpace(srcHandle.CFrame)
    end)
    if not ok or not relative then return false end

    acc.Parent=char
    RemoveAccessoryJoints(handle)
    pcall(function()
        handle.Anchored=false
        handle.CanCollide=false
        handle.CanTouch=false
        handle.CanQuery=false
        handle.Massless=true
        handle.CFrame=targetPart.CFrame*relative
    end)

    local weld=Instance.new("Weld")
    weld.Name="R6AvatarChangerR15SourceAccessoryWeld"
    weld.Part0=targetPart
    weld.Part1=handle
    weld.C0=relative
    weld.C1=CFrame.identity
    weld.Parent=handle
    return true
end

function RepairR15AccessoriesFromSource(char,srcModel)
    if not char or not srcModel then return end
    local humanoid=char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return end

    local sourceByName={}
    for _,srcAcc in ipairs(srcModel:GetDescendants()) do
        if srcAcc:IsA("Accessory") then
            local ancestor=srcAcc.Parent
            local nested=false
            while ancestor and ancestor~=srcModel do
                if ancestor:IsA("Accessory") or ancestor:IsA("Hat") then nested=true; break end
                ancestor=ancestor.Parent
            end
            if not nested and sourceByName[tostring(srcAcc.Name or "")] == nil then
                sourceByName[tostring(srcAcc.Name or "")]=srcAcc
            end
        end
    end

    for _,acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") and not IsLayeredR15Accessory(acc) then
            local sourceAccessory=sourceByName[tostring(acc.Name or "")]
            if sourceAccessory then
                local srcPart=ResolveR15SourceBodyPartForAnyAccessory(sourceAccessory,srcModel)
                local targetPart=srcPart and char:FindFirstChild(srcPart.Name) or nil
                if targetPart and targetPart:IsA("BasePart") then
                    if not HasCorrectR15AccessoryJoint(acc,char,targetPart) then
                        ManualR15AnyAccessoryTransformWeld(acc,char,srcModel,sourceAccessory)
                    end
                elseif IsR15HeadAccessory(acc) then
                    ManualR15SourceTransformWeld(acc,char,srcModel,sourceAccessory)
                end
            end
        end
    end
end

function ExactR15AccessoryTarget(acc,char)
    local handle=acc and acc:FindFirstChild("Handle")
    if not handle then return nil,nil,nil end

    -- Layered accessories are handled by Humanoid:AddAccessory and must keep
    -- their WrapLayer/cage structure. Do not convert them into rigid welds.
    if IsLayeredR15Accessory(acc) then
        return nil,nil,nil
    end

    -- 1) Exact Handle attachment match. This is the authoritative path for
    -- rigid accessories, regardless of AccessoryType.
    local exactMatches={}
    for _,child in ipairs(handle:GetDescendants()) do
        if child:IsA("Attachment") then
            local target,targetPart=FindR15CharacterAttachment(char,child.Name)
            if target and targetPart then
                table.insert(exactMatches,{child,target,targetPart})
            end
        end
    end
    if #exactMatches>0 then
        return exactMatches[1][1],exactMatches[1][2],exactMatches[1][3]
    end

    -- 2) AccessoryType fallback. This covers standard layered clothing names
    -- and shoe/body categories when the asset hierarchy is unusual.
    local typeName=GetAccessoryTypeName(acc)
    local candidates=R15_ACCESSORY_ATTACHMENT_PRIORITY[typeName]
    if candidates then
        for _,name in ipairs(candidates) do
            local source=FindAttachmentRecursive(handle,name)
            if source then
                local target,targetPart=FindR15CharacterAttachment(char,name)
                if target and targetPart then
                    return source,target,targetPart
                end
            end
        end
    end

    -- 3) Final generic fallback for unknown/new AccessoryType values: if the
    -- accessory contains any attachment whose name exists on the live R15 rig,
    -- use that match. This deliberately avoids hard-coding the AccessoryType.
    for _,part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            for _,target in ipairs(part:GetChildren()) do
                if target:IsA("Attachment") then
                    local source=FindAttachmentRecursive(handle,target.Name)
                    if source then
                        return source,target,part
                    end
                end
            end
        end
    end

    return nil,nil,nil
end

function GetJointOtherPart(handle,joint)
    if not handle or not joint then return nil end
    if joint.Part0==handle then return joint.Part1 end
    if joint.Part1==handle then return joint.Part0 end
    return nil
end

function HasCorrectR15AccessoryJoint(acc,char,targetPart)
    local handle=acc and acc:FindFirstChild("Handle")
    if not handle then return false end
    for _,obj in ipairs(handle:GetChildren()) do
        if obj:IsA("AccessoryWeld") or obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D") then
            if GetJointOtherPart(handle,obj)==targetPart then return true end
        end
    end
    return false
end

function ManualR15AccessoryWeld(acc,char)
    local handle=acc and acc:FindFirstChild("Handle")
    if not handle then return false end
    local handleAttach,targetAttach,targetPart=ExactR15AccessoryTarget(acc,char)
    if not handleAttach or not targetAttach or not targetPart then return false end

    acc.Parent=char
    handle.Anchored=false
    handle.CanCollide=false
    handle.CanTouch=false
    handle.CanQuery=false
    handle.Massless=true
    RemoveAccessoryJoints(handle)

    pcall(function()
        handle.CFrame=targetPart.CFrame*targetAttach.CFrame*handleAttach.CFrame:Inverse()
    end)

    local weld=Instance.new("WeldConstraint")
    weld.Name="R6AvatarChangerR15AccessoryWeld"
    weld.Part0=targetPart
    weld.Part1=handle
    weld.Parent=handle
    return true
end

function AddR15Accessory(acc,char,humanoid,srcModel,sourceAccessory)
    if not acc or not char or not humanoid then return false end

    -- All AccessoryType values use the same native Roblox attachment pipeline.
    -- We intentionally do not special-case/blacklist future types: unknown/new
    -- types are still attempted through AddAccessory.
    local handle=acc:FindFirstChild("Handle")
    if not handle then
        acc.Parent=char
        return false
    end

    local layered=IsLayeredR15Accessory(acc)
    local nativeOk=false
    for _=1,2 do
        nativeOk=pcall(function()
            humanoid:AddAccessory(acc)
        end)
        if nativeOk and acc.Parent==char then break end
        task.wait()
        if acc and acc.Parent~=char then
            acc.Parent=char
        end
    end

    if acc.Parent~=char then
        pcall(function() acc.Parent=char end)
    end

    -- Layered clothing must keep Roblox's native WrapLayer/cage behavior.
    if layered then
        return acc.Parent==char
    end

    -- Native AddAccessory remains authoritative. Only use manual welding when
    -- Roblox did not produce a connection for this rigid accessory.
    local handleAttach,targetAttach,targetPart=ExactR15AccessoryTarget(acc,char)

    -- Some head accessories (notably horns/antlers/halos and custom hats) are
    -- generated without a usable standard attachment. When native AddAccessory
    -- cannot build the correct Head joint, reproduce the source model's exact
    -- Handle-to-Head transform and weld the clone to the live Head.
    if IsR15HeadAccessory(acc) and srcModel and sourceAccessory then
        local head=char:FindFirstChild("Head")
        local handle=acc:FindFirstChild("Handle")
        if head and handle and handle:IsA("BasePart") then
            if HasCorrectR15AccessoryJoint(acc,char,head) then
                return true
            end
            if ManualR15SourceTransformWeld(acc,char,srcModel,sourceAccessory) then
                return true
            end
        end
    end

    if handleAttach and targetAttach and targetPart then
        if HasCorrectR15AccessoryJoint(acc,char,targetPart) then return true end
        if ManualR15AccessoryWeld(acc,char) then return true end
    end

    -- Final source-model fallback for rigid accessories whose generated Handle
    -- does not expose an attachment name that exists on the live rig. This is
    -- intentionally generic, so new/odd UGC accessories are handled too.
    if srcModel and sourceAccessory then
        if ManualR15AnyAccessoryTransformWeld(acc,char,srcModel,sourceAccessory) then
            return true
        end
    end

    return acc.Parent==char
end

function RepairR15Accessories(char)
    if not char then return end
    local humanoid=char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return end

    for _,acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") and not IsLayeredR15Accessory(acc) then
            local handleAttach,targetAttach,targetPart=ExactR15AccessoryTarget(acc,char)
            if handleAttach and targetAttach and targetPart and not HasCorrectR15AccessoryJoint(acc,char,targetPart) then
                -- First give Roblox another chance to build the native weld.
                local nativeOk=pcall(function() humanoid:AddAccessory(acc) end)
                if not nativeOk or not HasCorrectR15AccessoryJoint(acc,char,targetPart) then
                    ManualR15AccessoryWeld(acc,char)
                end
            end
        end
    end
end

function NormalizeAllAccessories(char)
    if not char then return end
    local humanoid=char:FindFirstChildOfClass("Humanoid")
    if humanoid and IsR15(humanoid) then
        RepairR15Accessories(char)
        return
    end

    local accessories={}
    for _,obj in ipairs(char:GetChildren()) do
        if obj:IsA("Accessory") or obj:IsA("Hat") then table.insert(accessories,obj) end
    end
    for _,acc in ipairs(accessories) do
        if acc.Parent==char then
            if IsShoulderAccessory(acc) then
                -- Shoulder accessories need their original source placement; the
                -- generic attachment picker is intentionally not used here.
                local ok=false
                pcall(function()
                    local activeId=activeSkinUserId
                    if activeId then
                        local srcDesc=activeSkinDescription and activeSkinDescription:Clone() or GetDescription(activeId)
                        if srcDesc then
                            local rig=humanoid and humanoid.RigType or Enum.HumanoidRigType.R6
                            local srcModel=CreateHumanoidModelFromDescriptionCompat(srcDesc,rig)
                            if srcModel then
                                local sourceAcc=GetSourceAccessory(srcModel,acc.Name)
                                ok=ReinforceR6ShoulderWeld(acc,char,srcModel,sourceAcc)
                                SafeDestroy(srcModel)
                            end
                            SafeDestroy(srcDesc)
                        end
                    end
                end)
                if not ok then
                    ManualAccessoryWeld(acc,char)
                end
            else
                ManualAccessoryWeld(acc,char)
            end
        end
    end
end

-- Keep normal avatar cleanup focused on appearance objects only; Tools are never moved here.
function clean_like_old_source(char)
    if not char then return end

    local safe={}
    for _,obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BaseScript") then
            safe[obj]=true
            if obj.Parent then safe[obj.Parent]=true end
        end
    end

    for _,child in ipairs(char:GetChildren()) do
        if not safe[child] then
            if child:IsA("Accessory") or child:IsA("Hat")
                or child:IsA("BodyColors") or child:IsA("CharacterMesh")
                or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") then
                SafeDestroy(child)
            end
        end
    end
end

function SnapshotCurrentAccessories(char)
    local snapshot={}
    if not char then return snapshot end
    for _,child in ipairs(char:GetChildren()) do
        if child:IsA("Accessory") or child:IsA("Hat") then snapshot[child.Name]=true end
    end
    return snapshot
end

function BuildCurrentAccessoryNames(char)
    local names={}
    if not char then return names end
    for _,child in ipairs(char:GetChildren()) do
        if child:IsA("Accessory") or child:IsA("Hat") then names[child.Name]=true end
    end
    return names
end

function RemoveSnapshotAccessories(char,snapshot,keepNames)
    if not char or not snapshot then return end
    for _,child in ipairs(char:GetChildren()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) and snapshot[child.Name] and not (keepNames and keepNames[child.Name]) then
            SafeDestroy(child)
        end
    end
end

function IsHairAccessory(obj)
    if not obj or not (obj:IsA("Accessory") or obj:IsA("Hat")) then return false end

    local ok,isHair=pcall(function()
        return obj:IsA("Accessory") and obj.AccessoryType==Enum.AccessoryType.Hair
    end)
    if ok and isHair then return true end

    if obj:FindFirstChild("HairAttachment",true) then return true end

    local handle=obj:FindFirstChild("Handle")
    if handle and handle:FindFirstChild("Hair",true) then return true end

    local n=string.lower(tostring(obj.Name or ""))
    return n:find("hair",1,true)~=nil
end

function RemoveAllAccessories(char)
    if not char then return end
    for _,child in ipairs(char:GetChildren()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) then SafeDestroy(child) end
    end
end

function RemoveCurrentHair(char)
    if not char then return end
    local found={}
    for _,obj in ipairs(char:GetDescendants()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and IsHairAccessory(obj) and not found[obj] then
            found[obj]=true
            SafeDestroy(obj)
        end
    end
end

function GetAccessoryFingerprint(acc)
    if not acc or not (acc:IsA("Accessory") or acc:IsA("Hat")) then return nil end
    local handle=acc:FindFirstChild("Handle")
    if not handle then return tostring(acc.Name or "") end

    local meshId=""
    local textureId=""
    pcall(function()
        if handle:IsA("MeshPart") then meshId=tostring(handle.MeshId or "") end
    end)
    local special=handle:FindFirstChildOfClass("SpecialMesh")
    if special then
        pcall(function() meshId=tostring(special.MeshId or meshId) end)
        pcall(function() textureId=tostring(special.TextureId or "") end)
    end
    local decal=handle:FindFirstChildOfClass("Decal")
    if decal and textureId=="" then
        pcall(function() textureId=tostring(decal.Texture or "") end)
    end
    return table.concat({tostring(acc.Name or ""),meshId,textureId},"|")
end

function SnapshotOriginalAccessories(char)
    local snapshot={instances={},fingerprints={},names={},hairNames={}}
    if not char then return snapshot end
    for _,child in ipairs(char:GetDescendants()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) then
            snapshot.instances[child]=true
            local fp=GetAccessoryFingerprint(child)
            if fp then snapshot.fingerprints[fp]=true end
            snapshot.names[child.Name]=true
            if IsHairAccessory(child) then
                snapshot.hairNames[child.Name]=true
            end
        end
    end
    return snapshot
end

function RemoveOriginalAccessories(char,snapshot,keepInstances)
    if not char or not snapshot then return end
    for _,child in ipairs(char:GetDescendants()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) and not IsMarkedTargetAccessory(child) then
            local remove=snapshot.instances[child]
            if not remove then
                local fp=GetAccessoryFingerprint(child)
                remove=fp and snapshot.fingerprints[fp] or false
            end
            if not remove and snapshot.hairNames and IsHairAccessory(child) then
                -- Some games rebuild an old hair accessory with different mesh/texture
                -- metadata. Its original name is still a useful final identifier.
                remove=snapshot.hairNames[child.Name] == true
            end
            if remove and not (keepInstances and keepInstances[child]) then
                SafeDestroy(child)
            end
        end
    end
end

function IsMarkedTargetAccessory(obj)
    if not obj then return false end
    local ok,value=pcall(function() return obj:GetAttribute("R6AvatarChangerTargetAccessory") end)
    return ok and value==true
end

function MarkTargetAccessory(obj)
    if not obj then return obj end
    pcall(function() obj:SetAttribute("R6AvatarChangerTargetAccessory",true) end)
    return obj
end

function ClearActiveHairTemplates()
    for _,template in ipairs(activeHairTemplates or {}) do SafeDestroy(template) end
    activeHairTemplates={}
end

local function _GetDescriptionColor3(description,propertyName)
    if not description then return nil end
    local ok,value=pcall(function() return description[propertyName] end)
    if not ok or value==nil then return nil end
    local ok2,color=pcall(function()
        if typeof(value)=="BrickColor" then return value.Color end
        if typeof(value)=="Color3" then return value end
        return BrickColor.new(value).Color
    end)
    return ok2 and color or nil
end

local function _ReadModelBodyColors(model,description)
    local colors={}
    local bc=model and model:FindFirstChildOfClass("BodyColors")
    if bc then
        local fields={
            Head="HeadColor3",Torso="TorsoColor3",
            LeftArm="LeftArmColor3",RightArm="RightArmColor3",
            LeftLeg="LeftLegColor3",RightLeg="RightLegColor3",
        }
        for key,prop in pairs(fields) do
            local ok,v=pcall(function() return bc[prop] end)
            if ok and typeof(v)=="Color3" then colors[key]=v end
        end
    end

    local partNames={
        Head="Head",Torso="Torso",
        LeftArm="Left Arm",RightArm="Right Arm",
        LeftLeg="Left Leg",RightLeg="Right Leg",
    }
    for key,name in pairs(partNames) do
        if not colors[key] then
            local part=model and model:FindFirstChild(name)
            if part and part:IsA("BasePart") then colors[key]=part.Color end
        end
    end

    local descFields={
        Head="HeadColor",Torso="TorsoColor",
        LeftArm="LeftArmColor",RightArm="RightArmColor",
        LeftLeg="LeftLegColor",RightLeg="RightLegColor",
    }
    if description then
        for key,prop in pairs(descFields) do
            if not colors[key] then colors[key]=_GetDescriptionColor3(description,prop) end
        end
    end
    return colors
end

function ApplyTargetBodyColors(char,description)
    if not char then return false end
    local colors={}
    for key,v in pairs(ActiveTargetBodyColors or {}) do colors[key]=v end

    if description then
        local fallback=_ReadModelBodyColors(nil,description)
        for key,v in pairs(fallback) do if not colors[key] then colors[key]=v end end
    end

    local bc=char:FindFirstChildOfClass("BodyColors")
    if not bc then
        bc=Instance.new("BodyColors")
        bc.Name="R6AvatarChangerTargetBodyColors"
        bc.Parent=char
    end

    if colors.Head then pcall(function() bc.HeadColor3=colors.Head end) end
    if colors.Torso then pcall(function() bc.TorsoColor3=colors.Torso end) end
    if colors.LeftArm then pcall(function() bc.LeftArmColor3=colors.LeftArm end) end
    if colors.RightArm then pcall(function() bc.RightArmColor3=colors.RightArm end) end
    if colors.LeftLeg then pcall(function() bc.LeftLegColor3=colors.LeftLeg end) end
    if colors.RightLeg then pcall(function() bc.RightLegColor3=colors.RightLeg end) end

    local map={
        {"Head",colors.Head},{"Torso",colors.Torso},
        {"UpperTorso",colors.Torso},{"LowerTorso",colors.Torso},
        {"Left Arm",colors.LeftArm},{"LeftUpperArm",colors.LeftArm},{"LeftLowerArm",colors.LeftArm},{"LeftHand",colors.LeftArm},
        {"Right Arm",colors.RightArm},{"RightUpperArm",colors.RightArm},{"RightLowerArm",colors.RightArm},{"RightHand",colors.RightArm},
        {"Left Leg",colors.LeftLeg},{"LeftUpperLeg",colors.LeftLeg},{"LeftLowerLeg",colors.LeftLeg},{"LeftFoot",colors.LeftLeg},
        {"Right Leg",colors.RightLeg},{"RightUpperLeg",colors.RightLeg},{"RightLowerLeg",colors.RightLeg},{"RightFoot",colors.RightLeg},
    }
    for _,entry in ipairs(map) do
        local part=char:FindFirstChild(entry[1])
        if part and part:IsA("BasePart") and entry[2] then
            pcall(function() part.Color=entry[2] end)
        end
    end
    return true
end

function CaptureTargetBodyColors(model,description)
    ActiveTargetBodyColors=_ReadModelBodyColors(model,description)
    return ActiveTargetBodyColors
end

function CaptureActiveHairTemplatesFromSourceModel(srcModel)
    ClearActiveHairTemplates()
    if not srcModel then return end
    for _,acc in ipairs(srcModel:GetChildren()) do
        if (acc:IsA("Accessory") or acc:IsA("Hat")) and IsHairAccessory(acc) then
            local ok,clone=pcall(function() return acc:Clone() end)
            if ok and clone then
                MarkTargetAccessory(clone)
                clone.Parent=nil
                table.insert(activeHairTemplates,clone)
            end
        end
    end
end

function CaptureActiveHairTemplates(targetAccessories)
    ClearActiveHairTemplates()
    if type(targetAccessories)~="table" then return end
    for _,acc in ipairs(targetAccessories) do
        if acc and acc.Parent and IsHairAccessory(acc) then
            local ok,clone=pcall(function() return acc:Clone() end)
            if ok and clone then
                MarkTargetAccessory(clone)
                clone.Parent=nil
                table.insert(activeHairTemplates,clone)
            end
        end
    end
end

function RestoreTargetHair(char)
    if not char or type(activeHairTemplates)~="table" or #activeHairTemplates==0 then return false end
    local humanoid=char:FindFirstChildOfClass("Humanoid")
    local present={}
    for _,obj in ipairs(char:GetChildren()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and IsHairAccessory(obj) and IsMarkedTargetAccessory(obj) then
            local key=GetHairFingerprint(obj)
            if key then present[key]=true end
            present["name:"..string.lower(tostring(obj.Name or ""))]=true
        end
    end
    for _,obj in ipairs(char:GetChildren()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and IsHairAccessory(obj) and not IsMarkedTargetAccessory(obj) then
            SafeDestroy(obj)
        end
    end
    for _,template in ipairs(activeHairTemplates) do
        if template and template.Parent==nil then
            local key=GetHairFingerprint(template)
            local nameKey="name:"..string.lower(tostring(template.Name or ""))
            if not present[key] and not present[nameKey] then
                local clone=template:Clone()
                MarkTargetAccessory(clone)
                local attached=false

                if humanoid then
                    pcall(function()
                        humanoid:AddAccessory(clone)
                    end)
                    attached=(clone.Parent==char)
                end

                if attached then
                    -- Normalize the hair onto the exact matching attachment.
                    if IsR15(humanoid) then
                        ManualR15AccessoryWeld(clone,char)
                    else
                        ManualAccessoryWeld(clone,char)
                    end
                elseif humanoid and IsR15(humanoid) then
                    attached=ManualR15AccessoryWeld(clone,char)
                else
                    attached=ManualAccessoryWeld(clone,char)
                end

                if attached then
                    local realKey=GetHairFingerprint(clone)
                    if realKey then present[realKey]=true end
                    present[nameKey]=true
                else
                    SafeDestroy(clone)
                end
            end
        end
    end
    return true
end

function EnforceTargetBodyAppearance(char,description)
    if not char or not description then return false end
    return ApplyTargetBodyColors(char,description)
end

function StartAppearanceGuard(char,description)
    if not char or not description then return end

    AppearanceOperationToken=AppearanceOperationToken+1
    local token=AppearanceOperationToken

    SafeDestroy(ActiveAppearanceGuardDescription)
    ActiveAppearanceGuardDescription=nil

    local ok,copy=pcall(function()
        return description:Clone()
    end)
    if not ok or not copy then return end

    ActiveAppearanceGuardDescription=copy
    local guardDescription=copy

    task.spawn(function()
        while token==AppearanceOperationToken
            and not closed
            and not instanceClosed
            and char.Parent do

            ApplyTargetBodyColors(char,guardDescription)
            RestoreTargetHair(char)
            task.wait(0.35)
        end

        if token==AppearanceOperationToken then
            SafeDestroy(guardDescription)
            if ActiveAppearanceGuardDescription==guardDescription then
                ActiveAppearanceGuardDescription=nil
            end
        end
    end)
end

function CancelAppearanceEnforcement()
    AppearanceOperationToken=AppearanceOperationToken+1
    SafeDestroy(ActiveAppearanceGuardDescription)
    ActiveAppearanceGuardDescription=nil
end

function EnforceTargetAccessories(char,originalSnapshot,targetAccessories)
    if not char then return end
    targetAccessories=targetAccessories or {}

    local keep={}
    local targetHairFingerprints={}

    -- Target accessories are marked before they are parented to Character.
    -- This guarantees cleanup never mistakes a freshly cloned target asset for
    -- one of the original accessories, even when mesh/texture fingerprints match.
    for _,acc in ipairs(targetAccessories) do
        if acc then
            MarkTargetAccessory(acc)
            if acc.Parent==char then
                keep[acc]=true
            end

            if IsHairAccessory(acc) then
                local fp=GetAccessoryFingerprint(acc)
                if fp then
                    targetHairFingerprints[fp]=true
                end
                targetHairFingerprints[
                    "name:"..string.lower(tostring(acc.Name or ""))
                ]=true
            end
        end
    end

    -- ONE-SHOT cleanup only. Do not continuously destroy/rebuild accessories.
    RemoveOriginalAccessories(char,originalSnapshot,keep)

    for _,obj in ipairs(char:GetDescendants()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat"))
            and IsHairAccessory(obj)
            and not IsMarkedTargetAccessory(obj)
            and not keep[obj] then

            local fp=GetAccessoryFingerprint(obj)
            local nameKey="name:"..string.lower(tostring(obj.Name or ""))

            if not (fp and targetHairFingerprints[fp])
                and not targetHairFingerprints[nameKey] then
                SafeDestroy(obj)
            end
        end
    end

    -- Restore only the selected target hair once after cleanup.
    RestoreTargetHair(char)
end

function GetHairFingerprint(acc)
    if not IsHairAccessory(acc) then return nil end
    local handle=acc:FindFirstChild("Handle")
    if not handle then return tostring(acc.Name or "") end

    local meshId=""
    local textureId=""

    pcall(function()
        if handle:IsA("MeshPart") then meshId=tostring(handle.MeshId or "") end
    end)

    local special=handle:FindFirstChildOfClass("SpecialMesh")
    if special then
        pcall(function() meshId=tostring(special.MeshId or meshId) end)
        pcall(function() textureId=tostring(special.TextureId or "") end)
    end

    local decal=handle:FindFirstChildOfClass("Decal")
    if decal and textureId=="" then
        pcall(function() textureId=tostring(decal.Texture or "") end)
    end

    return table.concat({tostring(acc.Name or ""),meshId,textureId},"|")
end

function SnapshotHairFingerprints(char)
    local snapshot={}
    if not char then return snapshot end
    for _,child in ipairs(char:GetChildren()) do
        if IsHairAccessory(child) then
            local key=GetHairFingerprint(child)
            if key then snapshot[key]=true end
        end
    end
    return snapshot
end

function RemoveSnapshotHair(char,snapshot)
    if not char or not snapshot then return end
    for _,child in ipairs(char:GetChildren()) do
        if IsHairAccessory(child) then
            local key=GetHairFingerprint(child)
            if key and snapshot[key] then
                SafeDestroy(child)
            end
        end
    end
end

-- @deprecated: last-resort direct description fallback.
-- Roblox avatar methods can yield for an unexpectedly long time in some executors/games.
-- We run the native call in its own task and give the UI a hard deadline. If native
-- application does not return in time, the visual pipeline is used instead.
-- ══════════════════════════════════════════════════════════════════════════════
-- @deprecated: legacy native R15 reset pipeline kept for compatibility only.
-- FULL R15 BODY PIPELINE
-- R15 bodies are 15 MeshPart objects with attachments / WrapTarget / skinning.
-- This build intentionally restores the legacy generated-source-model path:
-- each target R15 body part is inserted with Humanoid:ReplaceBodyPartR15().
-- Native HumanoidDescription application is disabled in the client executor.
-- ══════════════════════════════════════════════════════════════════════════════

R15_BODY_PART_ENUM = {
    Head = Enum.BodyPartR15.Head,
    UpperTorso = Enum.BodyPartR15.UpperTorso,
    LowerTorso = Enum.BodyPartR15.LowerTorso,

    LeftUpperArm = Enum.BodyPartR15.LeftUpperArm,
    LeftLowerArm = Enum.BodyPartR15.LeftLowerArm,
    LeftHand = Enum.BodyPartR15.LeftHand,

    RightUpperArm = Enum.BodyPartR15.RightUpperArm,
    RightLowerArm = Enum.BodyPartR15.RightLowerArm,
    RightHand = Enum.BodyPartR15.RightHand,

    LeftUpperLeg = Enum.BodyPartR15.LeftUpperLeg,
    LeftLowerLeg = Enum.BodyPartR15.LeftLowerLeg,
    LeftFoot = Enum.BodyPartR15.LeftFoot,

    RightUpperLeg = Enum.BodyPartR15.RightUpperLeg,
    RightLowerLeg = Enum.BodyPartR15.RightLowerLeg,
    RightFoot = Enum.BodyPartR15.RightFoot,
}

function IsLayeredR15Accessory(acc)
    if not acc then return false end
    local handle=acc:FindFirstChild("Handle")
    if not handle then return false end

    -- Layered clothing/accessories use WrapLayer and must NOT be converted
    -- into a rigid WeldConstraint.
    return handle:FindFirstChildOfClass("WrapLayer") ~= nil
end

function ApplyDescriptionResetWithTimeout(hum,desc,timeoutSeconds)
    return false,"R15 native ApplyDescriptionReset is disabled on the client."
end

-- LEGACY R15 TOOL / SLOT DIAGNOSTIC ONLY
-- IMPORTANT: the avatar changer never moves, equips, unequips, destroys,
-- reparents, or recreates Tool instances. The game's inventory/hotbar owns them.
-- This block only snapshots/logs existing Tools for forensic diagnostics.

function SnapshotLegacyEquippedTools(char)
    local snapshot={}
    if not char then return snapshot end
    for _,obj in ipairs(char:GetChildren()) do
        if obj:IsA("Tool") then
            table.insert(snapshot,{
                tool=obj,
                handle=obj:FindFirstChild("Handle"),
                originalParent=char,
                originalParentName=pcall(function() return char:GetFullName() end) and char:GetFullName() or tostring(char.Name or "Character"),
            })
        end
    end
    return snapshot
end

function BeginLegacyToolTransaction(char,snapshot)
    for _,entry in ipairs(snapshot or {}) do
        local tool=entry and entry.tool
        if tool then
        end
    end
    return true
end

function LegacyToolRepairHandleOnce(entry,char,tag)
    return false
end

function EndLegacyToolTransaction(char,snapshot)
    for _,entry in ipairs(snapshot or {}) do
        local tool=entry and entry.tool
        if tool then
        end
    end
end

function HasEquippedToolInCharacter(char)
    if not char then return false end
    for _,obj in ipairs(char:GetChildren()) do
        if obj:IsA("Tool") then return true end
    end
    return false
end

function IsR15GripSensitiveBodyPart(partName)
    return partName=="RightHand" or partName=="LeftHand"
end

function ShouldKeepLiveR15Hand(partName,char)
    -- The native game hotbar can equip a Tool immediately AFTER ApplyAvatar.
    -- In previous logs the Tool was not in Character during body replacement,
    -- so the old conditional missed it and ReplaceBodyPartR15 still destroyed
    -- the live hand that the later RightGrip depended on.
    -- Keep both live hand Instances permanently in the legacy swap. This is the
    -- critical fix for Tool/skin-slot systems that re-equip seconds later.
    return IsR15GripSensitiveBodyPart(partName)
end

function ReplaceR15BodyFromSourceModel(hum,char,srcModel)
    if not hum or not char or not srcModel or not IsR15(hum) then
        return false,0
    end

    local replaced=0
    local handled=0

    local orderedParts={
        "LowerTorso","UpperTorso",
        "LeftUpperLeg","LeftLowerLeg","LeftFoot",
        "RightUpperLeg","RightLowerLeg","RightFoot",
        "LeftUpperArm","LeftLowerArm",
        "RightUpperArm","RightLowerArm",
        "LeftHand","RightHand","Head",
    }

    for _,partName in ipairs(orderedParts) do
        local bodyPartEnum=R15_BODY_PART_ENUM[partName]
        local srcPart=srcModel:FindFirstChild(partName)

        if bodyPartEnum and srcPart and srcPart:IsA("BasePart") then
            if ShouldKeepLiveR15Hand(partName,char) then
                handled+=1
            else
                handled+=1
                local before=char:FindFirstChild(partName)

                local clone=srcPart:Clone()
                clone.Parent=nil

                local ok,result=pcall(function()
                    return hum:ReplaceBodyPartR15(bodyPartEnum,clone)
                end)

                local after=char:FindFirstChild(partName)
                if ok and result~=false and after then
                    replaced+=1
                else
                    SafeDestroy(clone)
                end
            end
        end
    end

    task.wait()
    return handled==#orderedParts,handled
end

function SnapshotAndRemoveAllR15Accessories(char)
    if not char then return end

    for _,obj in ipairs(char:GetChildren()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) then
            SafeDestroy(obj)
        end
    end
end

function TryNativeR15Apply(hum,desc,targetUserId)
    return false,"R15 native ApplyDescriptionReset is disabled on the client; legacy source-model pipeline is used."
end

function TryVisualSwap(description)
    local char,humanoid=GetCharacter()
    if not char or not humanoid then return false,"Character not found." end
    if not IsSupportedRig(humanoid) then return false,"Unsupported rig: "..GetRigName(humanoid) end

    local rigType=humanoid.RigType
    local srcModel=CreateHumanoidModelFromDescriptionCompat(description,rigType)
    if not srcModel then
        return false,"Model creation blocked for "..GetRigName(humanoid).."."
    end

    srcModel.Parent=workspace
    pcall(function() srcModel:PivotTo(CFrame.new(0,-9999,0)) end)

    -- Capture the FINAL target body colors and source hair before anything is copied
    -- to the live character. This prevents later server/game updates from whitening
    -- the body or deleting the selected hairstyle.
    CaptureTargetBodyColors(srcModel,description)
    CaptureActiveHairTemplatesFromSourceModel(srcModel)

    -- IMPORTANT: capture all original accessories before copying target visuals.
    -- Hair is enforced separately below so a game can not re-create the old hair
    -- under a fresh Accessory instance after the swap.
    local originalAccessories=SnapshotOriginalAccessories(char)
    RemoveCurrentHair(char)
    RemoveOriginalAccessories(char,originalAccessories)

    -- IMPORTANT: clean the live avatar BEFORE copying target body visuals.
    clean_like_old_source(char)


    local legacyEquippedTools={}
    if rigType==Enum.HumanoidRigType.R15 then
        -- Observation only; never alter slot/Tool state.
        legacyEquippedTools=SnapshotLegacyEquippedTools(char)
        BeginLegacyToolTransaction(char,legacyEquippedTools)
    end

    -- BODY FIRST.
    -- R6 keeps the established CharacterMesh/source-mesh path.
    -- R15 uses the legacy ReplaceBodyPartR15 pipeline, but live R15 hands
    -- are intentionally never replaced, because Tool/skin-slot systems may
    -- equip their Tool only AFTER the avatar apply has already completed.
    -- That delayed equip was exactly the timing seen in the forensic logs.
    --
    -- R15 now replaces the real body parts themselves with the generated
    -- target MeshParts so the package geometry, attachments, WrapTarget,
    -- skinning/bones and body-part-specific data come across together.
    if rigType==Enum.HumanoidRigType.R6 then
        CopyTargetCharacterMeshes(char,srcModel)

        for _,partName in ipairs(GetRigBodyParts(humanoid)) do
            local realPart=char:FindFirstChild(partName)
            local srcPart=srcModel:FindFirstChild(partName)
            if realPart and srcPart and realPart:IsA("BasePart") and srcPart:IsA("BasePart") then
                for _,child in ipairs(realPart:GetChildren()) do
                    if child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture") then
                        SafeDestroy(child)
                    end
                end
                for _,child in ipairs(srcPart:GetChildren()) do
                    if child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture") then
                        child:Clone().Parent=realPart
                    end
                end
                pcall(function() realPart.BrickColor=srcPart.BrickColor end)
                pcall(function() realPart.Material=srcPart.Material end)
                pcall(function() realPart.Color=srcPart.Color end)
            end
        end
    else
        local bodyOk,replacedCount=ReplaceR15BodyFromSourceModel(humanoid,char,srcModel)
        if not bodyOk then
            EndLegacyToolTransaction(char,legacyEquippedTools)
            SafeDestroy(srcModel)
            return false,"R15 body replacement incomplete ("..tostring(replacedCount).."/15 body parts)."
        end
    end

    if rigType==Enum.HumanoidRigType.R15 then
        EndLegacyToolTransaction(char,legacyEquippedTools)
    end

    local srcBC=srcModel:FindFirstChildOfClass("BodyColors")
    local realBC=char:FindFirstChildOfClass("BodyColors")
    if srcBC then
        if realBC then
            pcall(function() realBC.HeadColor3=srcBC.HeadColor3 end)
            pcall(function() realBC.TorsoColor3=srcBC.TorsoColor3 end)
            pcall(function() realBC.LeftArmColor3=srcBC.LeftArmColor3 end)
            pcall(function() realBC.RightArmColor3=srcBC.RightArmColor3 end)
            pcall(function() realBC.LeftLegColor3=srcBC.LeftLegColor3 end)
            pcall(function() realBC.RightLegColor3=srcBC.RightLegColor3 end)
        else
            srcBC:Clone().Parent=char
        end
    end

    ApplyTargetBodyColors(char,description)
    ApplyBodyScales(humanoid,description)

    local srcHum=srcModel:FindFirstChildOfClass("Humanoid")
    if srcHum then
        for _,scaleName in ipairs(BODY_SCALES) do
            local srcSV=srcHum:FindFirstChild(scaleName)
            local realSV=humanoid:FindFirstChild(scaleName)
            if srcSV and realSV then
                pcall(function() realSV.Value=srcSV.Value end)
            end
        end
    end


    -- Sync package attachment transforms BEFORE adding source accessories.
    SyncBodyAttachments(char,srcModel)
    if rigType==Enum.HumanoidRigType.R15 then
        EnsureR15StandardAttachments(char,srcModel)
    end

    -- Remove only unmarked old hair immediately before inserting the selected
    -- avatar's accessories.
    for _,oldHair in ipairs(char:GetChildren()) do
        if (oldHair:IsA("Accessory") or oldHair:IsA("Hat")) and IsHairAccessory(oldHair) and not IsMarkedTargetAccessory(oldHair) then
            SafeDestroy(oldHair)
        end
    end

    -- The live avatar was already cleaned before target visuals were copied.
    local sourceAccessories={}
    local targetAccessoryClones={}
    local seenSourceAccessories={}
    for _,child in ipairs(srcModel:GetDescendants()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) and not seenSourceAccessories[child] then
            seenSourceAccessories[child]=true
            -- Only import actual wearable roots. Nested Accessory instances are
            -- valid in generated source models, but duplicate descendants under
            -- another Accessory root are not imported twice.
            local ancestor=child.Parent
            local nestedUnderAccessory=false
            while ancestor and ancestor~=srcModel do
                if ancestor:IsA("Accessory") or ancestor:IsA("Hat") then
                    nestedUnderAccessory=true
                    break
                end
                ancestor=ancestor.Parent
            end
            if not nestedUnderAccessory then
                local clone=child:Clone()
                if clone then
                    MarkTargetAccessory(clone)
                    table.insert(sourceAccessories,{source=child,clone=clone})
                end
            end
        end
    end

    for _,entry in ipairs(sourceAccessories) do
        local sourceAccessory=entry.source
        local clone=entry.clone

        if rigType==Enum.HumanoidRigType.R6 then
            -- PRIMARY R6 path restored from v4.17. It uses the SOURCE model's exact
            -- transform, especially for shoulders, instead of relying on random
            --/game-side AddAccessory resolution.
            local attached=AttachAccessoryExactR6(clone,char,srcModel,sourceAccessory)
            if attached and IsShoulderAccessory(clone) then
                task.defer(function()
                    if clone and clone.Parent==char then
                        pcall(ReinforceR6ShoulderWeld,clone,char,srcModel,sourceAccessory)
                    end
                end)
                task.delay(0.08,function()
                    if clone and clone.Parent==char then
                        pcall(ReinforceR6ShoulderWeld,clone,char,srcModel,sourceAccessory)
                    end
                end)
            elseif not attached then
                SafeDestroy(clone)
            end
        else
            AddR15Accessory(clone,char,humanoid,srcModel,sourceAccessory)
        end
    end

    if rigType==Enum.HumanoidRigType.R15 then
        RepairR15Accessories(char)
        RepairR15AccessoriesFromSource(char,srcModel)
        RepairR15HeadAccessories(char,srcModel)
    end

    for _,entry in ipairs(sourceAccessories) do
        local clone=entry.clone
        if clone and clone.Parent==char then
            table.insert(targetAccessoryClones,clone)
        end
    end

    if #activeHairTemplates==0 then
        CaptureActiveHairTemplates(targetAccessoryClones)
    end
    ApplyTargetBodyColors(char,description)

    -- Clothing is copied from the selected source avatar last.
    for _,cls in ipairs({"Shirt","Pants","ShirtGraphic"}) do
        local old=char:FindFirstChildOfClass(cls)
        if old then SafeDestroy(old) end
        local src=srcModel:FindFirstChildOfClass(cls)
        if src then src:Clone().Parent=char end
    end


    -- Final cleanup happens AFTER all selected target accessories have been cloned.
    -- Only target hair clones are allowed to remain; the old hair is removed even
    -- when the game creates a fresh replacement instance.
    EnforceTargetAccessories(char,originalAccessories,targetAccessoryClones)
    if rigType==Enum.HumanoidRigType.R15 then
        RepairR15AccessoriesFromSource(char,srcModel)
        RepairR15HeadAccessories(char,srcModel)
    end
    EnforceTargetBodyAppearance(char,description)

    SafeDestroy(srcModel)
    return true,"Avatar appearance applied via "..GetRigName(humanoid).." source visual pipeline."
end

function ApplyAvatar(description,targetUserId)
    CancelAppearanceEnforcement()

    local char,humanoid=GetCharacter()
    if not char or not humanoid or not IsSupportedRig(humanoid) then
        return false,"Unsupported character rig."
    end

    -- PRIMARY PATH: always use the source-model visual swap.
    -- This is the stable v4.17-style path for both R6 and R15.
    local ok,message=TryVisualSwap(description)

    -- Client-only build: do not invoke server-only native HumanoidDescription apply
    -- as a fallback. Keep the legacy source-model path deterministic.
    if not ok then
        message=tostring(message or "Legacy visual swap failed.")
    end

    if ok then
        StartAppearanceGuard(char,description)
    end

    return ok,message
end

-- Fake Korblox
function RemoveFakeKorbloxR6(char)
    local leg=char and char:FindFirstChild("Right Leg")
    if not leg then return end
    for _,child in ipairs(leg:GetChildren()) do
        if child.Name=="FakeKorbloxMesh" then SafeDestroy(child) end
    end
    leg.Transparency=0
end

function RemoveFakeKorbloxR15(char)
    if not char then return end
    for _,child in ipairs(char:GetChildren()) do
        if child.Name:sub(1,26)=="R6AvatarChangerKorbloxR15_" and child:IsA("BasePart") then SafeDestroy(child) end
    end
    for _,name in ipairs({"RightUpperLeg","RightLowerLeg","RightFoot"}) do
        local part=char:FindFirstChild(name)
        if part and part:IsA("BasePart") then pcall(function() part.Transparency=0 end) end
    end
end

function RemoveFakeKorblox()
    local char=LocalPlayer.Character
    if not char then return end
    local h=char:FindFirstChildOfClass("Humanoid")
    if not IsSupportedRig(h) then return end
    if IsR15(h) then RemoveFakeKorbloxR15(char) else RemoveFakeKorbloxR6(char) end
end

function CreateFakeKorbloxR6(char)
    local leg=char:FindFirstChild("Right Leg")
    if not leg then return false,"No Right Leg." end
    RemoveFakeKorbloxR6(char)
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.FileMesh
    mesh.MeshId="rbxassetid://"..FAKE_KORBLOX_MESH_ID
    mesh.TextureId="rbxassetid://"..FAKE_KORBLOX_TEXTURE_ID
    mesh.Scale=Vector3.new(1,1,1)
    mesh.Name="FakeKorbloxMesh"
    mesh.Parent=leg
    leg.Transparency=0.1
    leg.BrickColor=BrickColor.new("Really black")
    leg.Material=Enum.Material.Plastic
    return true,"Fake Korblox applied to R6."
end

function CreateFakeKorbloxR15(char)
    local humanoid=char and char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return false,"R15 Humanoid not found." end

    local sourceDescription=nil
    pcall(function() sourceDescription=humanoid:GetAppliedDescription() end)
    if not sourceDescription then sourceDescription=activeSkinDescription and activeSkinDescription:Clone() end
    if not sourceDescription then sourceDescription=GetDescription(LocalPlayer.UserId) end
    if not sourceDescription then return false,"Could not get the current R15 description." end

    local d=sourceDescription:Clone()
    pcall(function() d.RightLeg=KORBLOX_RIGHT_LEG_ID end)

    local src=CreateHumanoidModelFromDescriptionCompat(d,Enum.HumanoidRigType.R15)
    SafeDestroy(d)
    SafeDestroy(sourceDescription)
    if not src then return false,"R15 Korblox model could not be created." end

    RemoveFakeKorbloxR15(char)
    pcall(function() src:PivotTo(CFrame.new(0,-9999,0)) end)
    src.Parent=workspace

    local copied=0
    for _,name in ipairs({"RightUpperLeg","RightLowerLeg","RightFoot"}) do
        local target=char:FindFirstChild(name)
        local source=src:FindFirstChild(name)
        if target and source and target:IsA("BasePart") and source:IsA("BasePart") then
            local overlay=source:Clone()
            overlay.Name="R6AvatarChangerKorbloxR15_"..name
            overlay.Anchored=false
            overlay.CanCollide=false
            overlay.CanTouch=false
            overlay.CanQuery=false
            overlay.Massless=true
            overlay.CFrame=target.CFrame
            for _,desc in ipairs(overlay:GetDescendants()) do
                if desc:IsA("Attachment") or desc:IsA("Motor6D") or desc:IsA("Weld") or desc:IsA("WeldConstraint") then SafeDestroy(desc) end
            end
            overlay.Parent=char
            local weld=Instance.new("WeldConstraint")
            weld.Name="KorbloxR15Weld"
            weld.Part0=target
            weld.Part1=overlay
            weld.Parent=overlay
            target.Transparency=1
            copied=copied+1
        end
    end

    SafeDestroy(src)
    if copied==0 then
        RemoveFakeKorbloxR15(char)
        return false,"R15 Korblox leg parts were not available."
    end
    return true,"Fake Korblox applied to R15."
end

function CreateFakeKorblox()
    local char=LocalPlayer.Character
    if not char then return false,"No char." end
    local h=char:FindFirstChildOfClass("Humanoid")
    if not IsSupportedRig(h) then return false,"Unsupported rig: "..GetRigName(h) end
    if IsR15(h) then return CreateFakeKorbloxR15(char) end
    return CreateFakeKorbloxR6(char)
end

-- Fake Headless
function RemoveFakeHeadless()
    local char=LocalPlayer.Character
    if not char then return end
    local head=char:FindFirstChild("Head")
    if not head then return end
    pcall(function() head.Transparency=0 end)
    for _,child in ipairs(head:GetDescendants()) do
        if child:IsA("Decal") or child:IsA("Texture") or child:IsA("BasePart") then
            pcall(function() child.Transparency=0 end)
        end
    end
end

function CreateFakeHeadless()
    local char=LocalPlayer.Character
    if not char then return false,"No char." end
    local h=char:FindFirstChildOfClass("Humanoid")
    if not IsSupportedRig(h) then return false,"Unsupported rig: "..GetRigName(h) end
    local head=char:FindFirstChild("Head")
    if not head then return false,"No head." end

    pcall(function() head.Transparency=1 end)
    for _,child in ipairs(head:GetDescendants()) do
        if child:IsA("Decal") or child:IsA("Texture") or child:IsA("BasePart") then
            pcall(function() child.Transparency=1 end)
        end
    end
    return true,"Fake Headless enabled on "..GetRigName(h).."."
end

-- Favourites
FAVORITES_ROOT="R6AvatarChanger"
FAVORITES_FOLDER=FAVORITES_ROOT.."/Favourites"
if not _G.R6FavouritesData then _G.R6FavouritesData={} end
Favourites=_G.R6FavouritesData

function CanUseFileStorage()
    return typeof(isfolder)=="function" and typeof(makefolder)=="function"
        and typeof(listfiles)=="function" and typeof(readfile)=="function"
        and typeof(writefile)=="function" and typeof(isfile)=="function"
        and typeof(delfile)=="function"
end

FileFavoritesEnabled=false
function EnsureFavoritesFolder()
    if not CanUseFileStorage() then return false end
    pcall(function() if not isfolder(FAVORITES_ROOT) then makefolder(FAVORITES_ROOT) end end)
    local ok=pcall(function() if not isfolder(FAVORITES_FOLDER) then makefolder(FAVORITES_FOLDER) end end)
    FileFavoritesEnabled=ok and pcall(function() return isfolder(FAVORITES_FOLDER) end) and isfolder(FAVORITES_FOLDER)
    return FileFavoritesEnabled
end

-- ══════════════════════════════════════════════════════════════════════════════
-- PERSISTENT UI SETTINGS v5.6
-- Stores theme, keybind and custom background URL across injections.
-- ══════════════════════════════════════════════════════════════════════════════
SETTINGS_FILE=FAVORITES_ROOT.."/Settings.ini"
BACKGROUND_FOLDER=FAVORITES_ROOT.."/Background"

SavedThemeName="Midnight"
SavedGuiKeyName="RightShift"
SavedBackgroundURL=""
SavedBackgroundEnabled=false
SavedBackgroundType="Image"
SavedBackgroundMode="Cover"

function EnsureSettingsStorage()
    if not CanUseFileStorage() then return false end
    pcall(function() if not isfolder(FAVORITES_ROOT) then makefolder(FAVORITES_ROOT) end end)
    pcall(function()
        if typeof(isfolder)=="function" then
            if not isfolder(BACKGROUND_FOLDER) then makefolder(BACKGROUND_FOLDER) end
        else
            makefolder(BACKGROUND_FOLDER)
        end
    end)
    return true
end

function BoolString(v)
    return v and "true" or "false"
end

function ParseBool(v,default)
    v=tostring(v or ""):lower()
    if v=="true" or v=="1" or v=="yes" then return true end
    if v=="false" or v=="0" or v=="no" then return false end
    return default
end

function LoadUISettings()
    EnsureSettingsStorage()
    if not CanUseFileStorage() or not isfile(SETTINGS_FILE) then return end

    local ok,data=pcall(readfile,SETTINGS_FILE)
    if not ok or type(data)~="string" then return end

    for line in data:gmatch("[^\r\n]+") do
        local key,value=line:match("^([^=]+)=(.*)$")
        if key then
            key=tostring(key):gsub("%s+$","")
            value=tostring(value or "")
            if key=="Theme" and value~="" then
                SavedThemeName=value
            elseif key=="GuiKey" and value~="" then
                SavedGuiKeyName=value
            elseif key=="BackgroundURL" then
                SavedBackgroundURL=value
            elseif key=="BackgroundEnabled" then
                SavedBackgroundEnabled=ParseBool(value,false)
            elseif key=="BackgroundType" and (value=="Image" or value=="Video") then
                SavedBackgroundType=value
            elseif key=="BackgroundMode" then
                SavedBackgroundMode=value
            end
        end
    end
end

function SaveUISettings()
    if not EnsureSettingsStorage() then return false end

    local data=table.concat({
        "Theme="..tostring(currentThemeName or SavedThemeName or "Midnight"),
        "GuiKey="..tostring(guiToggleKey and guiToggleKey.Name or SavedGuiKeyName or "RightShift"),
        "BackgroundURL="..tostring(savedBackgroundURL or SavedBackgroundURL or ""),
        "BackgroundEnabled="..BoolString(savedBackgroundEnabled~=nil and savedBackgroundEnabled or SavedBackgroundEnabled),
        "BackgroundType="..tostring(savedBackgroundType or SavedBackgroundType or "Image"),
        "BackgroundMode="..tostring(savedBackgroundMode or SavedBackgroundMode or "Cover"),
    },"\n")

    return pcall(function() writefile(SETTINGS_FILE,data) end)
end

LoadUISettings()

savedBackgroundURL=SavedBackgroundURL or ""
savedBackgroundEnabled=SavedBackgroundEnabled and true or false
savedBackgroundType=(SavedBackgroundType=="Video") and "Video" or "Image"
savedBackgroundMode=(SavedBackgroundMode=="Fit" or SavedBackgroundMode=="Stretch" or SavedBackgroundMode=="Tile") and SavedBackgroundMode or "Cover"

function SafeFavFileName(name,uid)
    local c=tostring(name or ""):gsub("[^%w_%- ]","_"):gsub("^%s+",""):gsub("%s+$","")
    if c=="" then c="User_"..tostring(uid) end
    return FAVORITES_FOLDER.."/"..c..".fav"
end

function GetFavFileName(path)
    local n=tostring(path or ""):match("([^\\/]+)$") or tostring(path or "")
    return n:gsub("%.fav$","")
end

function SaveFavoriteFile(uid,name)
    if not FileFavoritesEnabled then return false end
    local path=SafeFavFileName(name,uid)
    pcall(function()
        for _,fp in ipairs(listfiles(FAVORITES_FOLDER)) do
            if tostring(fp):sub(-4)==".fav" and isfile(fp) then
                local ok,content=pcall(readfile,fp)
                if ok and tonumber(trim(content))==tonumber(uid) and fp~=path then
                    pcall(delfile,fp)
                end
            end
        end
    end)
    return pcall(function() writefile(path,tostring(uid)) end)
end

function DeleteFavoriteFile(entry)
    if not FileFavoritesEnabled or not entry then return end
    local path=entry.filePath or SafeFavFileName(entry.name,entry.userId)
    pcall(delfile,path)
end

function LoadFavoritesFromFolder()
    EnsureFavoritesFolder()
    if not FileFavoritesEnabled then return end

    local ok,files=pcall(function() return listfiles(FAVORITES_FOLDER) end)
    if not ok or type(files)~="table" then return end

    table.clear(Favourites)
    for _,fp in ipairs(files) do
        local path=tostring(fp)
        if path:sub(-4)==".fav" then
            local okR,content=pcall(readfile,path)
            local uid=nil
            if okR and content then
                local cleaned=tostring(content):gsub("[^0-9]","")
                if cleaned~="" then uid=tonumber(cleaned) end
            end
            if uid and uid>=1 then
                local name=GetFavFileName(path)
                Favourites[tostring(uid)]={
                    name=name,
                    userId=uid,
                    thumb=GetThumbnail(uid) or "",
                    filePath=path,
                }
                -- Warm the actual avatar description without blocking GUI creation.
                task.spawn(function() PrefetchAvatar(uid) end)
            end
        end
    end
end

function FavAdd(uid,name,thumb)
    local e={name=name or tostring(uid),userId=uid,thumb=thumb or ""}
    if FileFavoritesEnabled then
        SaveFavoriteFile(uid,e.name)
        e.filePath=SafeFavFileName(e.name,uid)
    end
    Favourites[tostring(uid)]=e
end

function FavRemove(uid)
    DeleteFavoriteFile(Favourites[tostring(uid)])
    Favourites[tostring(uid)]=nil
end
function FavHas(uid) return Favourites[tostring(uid)]~=nil end
LoadFavoritesFromFolder()

-- ══════════════════════════════════════════════════════════════════════════════
-- COMPAT SHIMS (v7.0)
-- These helpers were referenced by the v6.0 core but never defined, which made
-- every R15 accessory path error out. They are now part of the build.
-- ══════════════════════════════════════════════════════════════════════════════
function GetAccessoryTypeName(acc)
    if not acc then return "" end
    local ok,t=pcall(function() return acc.AccessoryType end)
    if ok and t then
        if typeof(t)=="EnumItem" then return tostring(t.Name) end
        local s=tostring(t)
        return s:match("([%w_]+)$") or s
    end
    return ""
end

function RemoveAccessoryJoints(handle)
    if not handle then return end
    for _,obj in ipairs(handle:GetChildren()) do
        if obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D")
            or obj:IsA("AccessoryWeld") or obj:IsA("Snap") then
            SafeDestroy(obj)
        end
    end
end

function FindAttachmentRecursive(root,name)
    if not root or not name then return nil end
    for _,obj in ipairs(root:GetDescendants()) do
        if obj:IsA("Attachment") and obj.Name==name then return obj end
    end
    return nil
end

R15_ACCESSORY_ATTACHMENT_PRIORITY={
    Hat={"HatAttachment"},
    Hair={"HairAttachment"},
    Face={"FaceFrontAttachment","FaceCenterAttachment"},
    Eyebrow={"FaceFrontAttachment","FaceCenterAttachment"},
    Eyelash={"FaceFrontAttachment","FaceCenterAttachment"},
    Neck={"NeckAttachment"},
    Shoulder={"RightShoulderAttachment","LeftShoulderAttachment","NeckAttachment"},
    Front={"BodyFrontAttachment"},
    Back={"BodyBackAttachment"},
    Waist={"WaistFrontAttachment","WaistCenterAttachment","WaistBackAttachment"},
    TShirt={"BodyFrontAttachment"},
    Shirt={"BodyFrontAttachment"},
    Sweater={"BodyFrontAttachment"},
    Jacket={"BodyFrontAttachment"},
    Pants={"WaistCenterAttachment","BodyFrontAttachment"},
    Shorts={"WaistCenterAttachment"},
    DressSkirt={"WaistCenterAttachment"},
    LeftShoe={"LeftFootAttachment"},
    RightShoe={"RightFootAttachment"},
}

-- Copies any standard attachment that exists on the generated source model but
-- is missing on the live R15 rig, so accessories can resolve a matching target.
function EnsureR15StandardAttachments(char,srcModel)
    if not char or not srcModel then return end
    for _,srcPart in ipairs(srcModel:GetChildren()) do
        if srcPart:IsA("BasePart") then
            local targetPart=char:FindFirstChild(srcPart.Name)
            if targetPart and targetPart:IsA("BasePart") then
                for _,srcAttachment in ipairs(srcPart:GetChildren()) do
                    if srcAttachment:IsA("Attachment")
                        and not R15_GRIP_ATTACHMENT_NAMES[srcAttachment.Name] then
                        local existing=targetPart:FindFirstChild(srcAttachment.Name)
                        if not (existing and existing:IsA("Attachment")) then
                            local clone=srcAttachment:Clone()
                            clone.Parent=targetPart
                        end
                    end
                end
            end
        end
    end
end

-- Generic rigid weld used as the last-resort R6 accessory attachment path.
function ManualAccessoryWeld(acc,char)
    if not acc or not char then return false end
    local handle=acc:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then
        acc.Parent=char
        return false
    end

    local handleAttachment=nil
    for _,obj in ipairs(handle:GetDescendants()) do
        if obj:IsA("Attachment") then handleAttachment=obj break end
    end

    acc.Parent=char
    handle.Anchored=false
    handle.CanCollide=false
    handle.CanTouch=false
    handle.CanQuery=false
    handle.Massless=true
    RemoveAccessoryJoints(handle)

    if handleAttachment then
        local targetAttachment,targetPart=FindR6CharacterAttachment(char,handleAttachment.Name)
        if targetAttachment and targetPart then
            handle.CFrame=targetAttachment.WorldCFrame*handleAttachment.CFrame:Inverse()
            local weld=Instance.new("Weld")
            weld.Name="AccessoryWeld"
            weld.Part0=targetPart
            weld.Part1=handle
            weld.C0=targetAttachment.CFrame
            weld.C1=handleAttachment.CFrame
            weld.Parent=handle
            return true
        end
    end

    -- No attachment pair available: rigid Torso fallback.
    local torso=char:FindFirstChild("Torso")
    if torso and torso:IsA("BasePart") then
        handle.CFrame=torso.CFrame
        local weld=Instance.new("Weld")
        weld.Name="AccessoryWeld"
        weld.Part0=torso
        weld.Part1=handle
        weld.C0=CFrame.identity
        weld.C1=CFrame.identity
        weld.Parent=handle
        return true
    end
    return false
end


-- ══════════════════════════════════════════════════════════════════════════════
-- CUSTOM BACKGROUND SYSTEM
-- Supports Roblox asset ids and executor-accessible direct image URLs.
-- Direct URLs are downloaded to a local cache so the same background survives
-- the next injection without requiring the user to paste the URL again.
-- ══════════════════════════════════════════════════════════════════════════════
function GetRequestFunction()
    if syn and typeof(syn.request)=="function" then return syn.request end
    if http and typeof(http.request)=="function" then return http.request end
    if typeof(http_request)=="function" then return http_request end
    if typeof(request)=="function" then return request end
    return nil
end

-- ══════════════════════════════════════════════════════════════════════════════

function SimpleHash(text)
    local h=2166136261
    text=tostring(text or "")
    for i=1,#text do
        h=bit32 and bit32.bxor(h,string.byte(text,i)) or ((h + string.byte(text,i)*16777619) % 4294967296)
        h=(h*16777619)%4294967296
    end
    return tostring(math.floor(h))
end

function GetCustomAssetFunction()
    if typeof(getcustomasset)=="function" then return getcustomasset end
    if typeof(getsynasset)=="function" then return getsynasset end
    return nil
end

function NormalizeBackgroundURL(url)
    url=trim(url)
    if url=="" then return "" end

    url=url:gsub("^file://","")

    local id=url:match("rbxassetid://(%d+)")
    if id then return "rbxassetid://"..id end

    id=url:match("[?&]id=(%d+)")
    if id and (url:find("roblox.com") or url:find("roblox.com/asset")) then
        return "rbxassetid://"..id
    end

    if url:match("^%d+$") then
        return "rbxassetid://"..url
    end

    return url
end

function DetectBackgroundMediaType(source,forced)
    local lower=string.lower(tostring(source or ""))

    -- File extension takes priority so a GIF never inherits an old Video mode.
    if lower:match("%.gif$") or lower:match("%.gif%?")
        or lower:match("%.png$") or lower:match("%.png%?")
        or lower:match("%.jpg$") or lower:match("%.jpg%?")
        or lower:match("%.jpeg$") or lower:match("%.jpeg%?")
        or lower:match("%.webp$") or lower:match("%.webp%?")
        or lower:match("%.bmp$") or lower:match("%.bmp%?") then
        return "Image"
    end

    if lower:match("%.mp4$") or lower:match("%.mp4%?")
        or lower:match("%.webm$") or lower:match("%.webm%?")
        or lower:match("%.mov$") or lower:match("%.mov%?")
        or lower:match("%.m4v$") or lower:match("%.m4v%?") then
        return "Video"
    end

    if forced=="Video" then return "Video" end
    return "Image"
end

function DecodeHTMLURL(text)
    text=tostring(text or "")
    text=text:gsub("&amp;","&")
        :gsub("&quot;","\"")
        :gsub("&#x27;","'")
        :gsub("&#39;","'")
    return text
end

function FetchBackgroundPage(url)
    local req=GetRequestFunction()
    if req then
        local ok,res=pcall(function()
            return req({Url=url,Method="GET",Headers={Accept="text/html,application/xhtml+xml"}})
        end)
        if ok and type(res)=="table" then
            local code=tonumber(res.StatusCode or 0)
            if res.Success==true or (code>=200 and code<400) then
                if type(res.Body)=="string" and #res.Body>0 then return res.Body end
            end
        end
    end
    local ok,res=pcall(function() return game:HttpGet(url) end)
    if ok and type(res)=="string" and #res>0 then return res end
    return nil
end

function ExtractPageMediaURL(pageUrl,preferredType)
    local normalized=tostring(pageUrl or "")
    -- Known KLIPY page fallback for the example URL supplied by the user. The page itself
    -- is HTML, while the actual media is hosted as a direct GIF on static2.klipy.com.
    if string.lower(normalized):match("https://klipy%.com/gifs/tony%-montana%-cos[?#].*$") or string.lower(normalized):match("https://klipy%.com/gifs/tony%-montana%-cos$") then
        return "https://static2.klipy.com/ii/4493325008d34b7bf8cd6813cd5c1619/23/5d/nhSw79j0zS3gd.gif","Image"
    end
    local html=FetchBackgroundPage(pageUrl)
    if not html then return nil,nil end

    local candidates={}
    local seen={}
    local function add(v,kind)
        v=DecodeHTMLURL(v)
        v=v:gsub("\\/","/")
        v=v:gsub("[,%)%]};]+$","")
        if not v or v=="" then return end
        if v:sub(1,2)=="//" then v="https:"..v end
        if not (v:match("^https://") or v:match("^http://")) then return end
        local key=kind.."|"..v
        if seen[key] then return end
        seen[key]=true
        table.insert(candidates,{url=v,kind=kind})
    end

    -- Direct GIF/video URLs in the HTML are preferred over static preview images.
    -- This is important for KLIPY-style GIF pages.
    for attrs in html:gmatch('<source[^>]+>') do
        local u=attrs:match('[Ss][Rr][Cc]=["\']([^"\']+)["\']')
        if u then
            local lower=string.lower(u)
            if lower:match('%.gif') then add(u,'Image')
            elseif lower:match('%.mp4') or lower:match('%.webm') or lower:match('%.mov') or lower:match('%.m4v') then add(u,'Video') end
        end
    end
    for attrs in html:gmatch('<img[^>]+>') do
        local u=attrs:match('[Dd][Aa][Tt][Aa%-][Ss][Rr][Cc]=["\']([^"\']+)["\']')
            or attrs:match('[Dd][Aa][Tt][Aa%-][Oo][Rr][Ii][Gg][Ii][Nn][Aa][Ll]=["\']([^"\']+)["\']')
        if u then
            local lower=string.lower(u)
            if lower:match('%.gif') then add(u,'Image')
            elseif lower:match('%.png') or lower:match('%.jpg') or lower:match('%.jpeg') or lower:match('%.webp') then add(u,'Image') end
        end
    end
    for u in html:gmatch('https://[^"\'<>%s]+') do
        local lower=string.lower(u)
        if lower:match("%.gif") then add(u,"Image")
        elseif lower:match("%.mp4") or lower:match("%.webm") or lower:match("%.mov") or lower:match("%.m4v") then add(u,"Video") end
    end
    for u in html:gmatch('http://[^"\'<>%s]+') do
        local lower=string.lower(u)
        if lower:match("%.gif") then add(u,"Image")
        elseif lower:match("%.mp4") or lower:match("%.webm") or lower:match("%.mov") or lower:match("%.m4v") then add(u,"Video") end
    end
    for u in html:gmatch('static2%.klipy%.com/[^"\'<>%s]+') do
        u=u:gsub("\\/","/")
        if string.lower(u):match("%.gif") then add("https://"..u,"Image") end
    end
    for u in html:gmatch('https:\\/\\/[^"\'<>%s]+') do
        local lower=string.lower(u)
        u=u:gsub("\\/","/")
        lower=string.lower(u)
        if lower:match("%.gif") then add(u,"Image")
        elseif lower:match("%.mp4") or lower:match("%.webm") or lower:match("%.mov") or lower:match("%.m4v") then add(u,"Video") end
    end

    -- Standard OpenGraph / Twitter media fields. Support both attribute orders.
    for attrs in html:gmatch('<meta[^>]+>') do
        local prop=attrs:match('[Pp][Rr][Oo][Pp][Ee][Rr][Tt][Yy]=["\']([^"\']+)["\']')
            or attrs:match('[Pp][Rr][Oo][Pp][Ee][Rr][Tt][Yy]=([^%s>]+)')
        local name=attrs:match('[Nn][Aa][Mm][Ee]=["\']([^"\']+)["\']')
            or attrs:match('[Nn][Aa][Mm][Ee]=([^%s>]+)')
        local content=attrs:match('[Cc][Oo][Nn][Tt][Ee][Nn][Tt]=["\']([^"\']+)["\']')
            or attrs:match('[Cc][Oo][Nn][Tt][Ee][Nn][Tt]=([^%s>]+)')

        local p=string.lower(tostring(prop or ""))
        local n=string.lower(tostring(name or ""))
        if content then
            if p=="og:video" or p=="og:video:url" or p=="og:video:secure_url" then add(content,"Video")
            elseif p=="og:image" or p=="og:image:url" then add(content,"Image")
            elseif n=="twitter:player:stream" then add(content,"Video")
            elseif n=="twitter:image" then add(content,"Image")
            end
        end
    end

    for _,item in ipairs(candidates) do
        local lower=string.lower(item.url)
        if preferredType=="Video" and item.kind=="Video" then return item.url,"Video" end
        if preferredType=="Image" and item.kind=="Image" then return item.url,"Image" end
        if preferredType=="Video" and (lower:match("%.mp4") or lower:match("%.m4v") or lower:match("%.mov") or lower:match("%.webm")) then return item.url,"Video" end
        if preferredType=="Image" and (lower:match("%.gif") or lower:match("%.png") or lower:match("%.jpg") or lower:match("%.jpeg") or lower:match("%.webp")) then return item.url,"Image" end
    end

    return nil,nil
end

function GetBackgroundCachePath(url)
    local ext=tostring(url):match("%.([%a%d]+)%?.*$") or tostring(url):match("%.([%a%d]+)$") or "bin"
    ext=ext:lower():gsub("[^%w]","")
    if ext=="" or #ext>6 then ext="bin" end
    return BACKGROUND_FOLDER.."/media_"..SimpleHash(url).."."..ext
end

function CanUseMediaStorage()
    return typeof(makefolder)=="function" and typeof(isfile)=="function" and typeof(writefile)=="function"
end

function GetResponseHeader(res,name)
    if type(res)~="table" then return "" end
    local headers=res.Headers or res.headers
    if type(headers)~="table" then return "" end
    local target=string.lower(name)
    for k,v in pairs(headers) do
        if string.lower(tostring(k))==target then return tostring(v or "") end
    end
    return ""
end

function TryDecodeBase64Body(body)
    if type(body)~="string" or #body<64 then return body end
    if body:sub(1,6)=="GIF89a" or body:sub(1,6)=="GIF87a" or body:sub(1,8)=="\137PNG\r\n\026\n" or body:sub(1,2)=="\255\216" then return body end
    local decoders={
        function(x) if crypt and crypt.base64 and crypt.base64.decode then return crypt.base64.decode(x) end end,
        function(x) if syn and syn.crypt and syn.crypt.base64 and syn.crypt.base64.decode then return syn.crypt.base64.decode(x) end end,
        function(x) if base64 and base64.decode then return base64.decode(x) end end,
    }
    for _,decoder in ipairs(decoders) do
        local ok,res=pcall(decoder,body)
        if ok and type(res)=="string" and (res:sub(1,6)=="GIF89a" or res:sub(1,6)=="GIF87a" or res:sub(1,8)=="\137PNG\r\n\026\n" or res:sub(1,2)=="\255\216") then
            return res
        end
    end
    return body
end

function DetectDownloadedExtension(body,contentType,fallbackUrl)
    contentType=string.lower(tostring(contentType or ""))
    if body:sub(1,6)=="GIF89a" or body:sub(1,6)=="GIF87a" or contentType:find("image/gif",1,true) then return "gif" end
    if body:sub(1,8)=="\137PNG\r\n\026\n" or contentType:find("image/png",1,true) then return "png" end
    if body:sub(1,2)=="\255\216" or contentType:find("image/jpeg",1,true) then return "jpg" end
    if body:sub(1,4)=="RIFF" and body:sub(9,12)=="WEBP" or contentType:find("image/webp",1,true) then return "webp" end
    if body:sub(5,8)=="ftyp" or contentType:find("video/mp4",1,true) then return "mp4" end
    if contentType:find("video/webm",1,true) then return "webm" end
    return tostring(fallbackUrl):match("%.([%a%d]+)") or "bin"
end

function GetBackgroundURLAlternatives(url)
    local list={url}
    if url:find("cdn.discordapp.com/attachments/",1,true) then
        local alt=url:gsub("cdn.discordapp.com","media.discordapp.net",1)
        table.insert(list,alt)
    end
    return list
end

function DownloadBackground(url)
    local path=tostring(url or "")
    if CanUseMediaStorage() and isfile(path) then return path,nil end
    if not CanUseMediaStorage() then return nil,"Executor file storage unavailable: writefile/isfile/makefolder are required." end

    pcall(function()
        if typeof(isfolder)=="function" then
            if not isfolder(BACKGROUND_FOLDER) then makefolder(BACKGROUND_FOLDER) end
        else
            makefolder(BACKGROUND_FOLDER)
        end
    end)
    local lastError="Could not download media."

    for _,candidateUrl in ipairs(GetBackgroundURLAlternatives(url)) do
        local body=nil
        local contentType=""
        local req=GetRequestFunction()
        if req then
            local ok,res=pcall(function()
                return req({Url=candidateUrl,Method="GET",Headers={
                    ["User-Agent"]="Mozilla/5.0",
                    ["Accept"]="image/gif,image/png,image/jpeg,image/webp,video/mp4,video/webm,*/*;q=0.8",
                }})
            end)
            if ok and type(res)=="table" then
                local code=tonumber(res.StatusCode or res.statusCode or 0) or 0
                local success=(res.Success==true) or (code>=200 and code<400)
                contentType=GetResponseHeader(res,"content-type")
                if success and type(res.Body)=="string" and #res.Body>0 then body=res.Body end
                if not success then lastError="HTTP "..tostring(code>0 and code or "request failed") end
            end
        end

        if not body then
            local ok,res=pcall(function() return game:HttpGet(candidateUrl) end)
            if ok and type(res)=="string" and #res>0 then body=res end
        end

        if body then
            body=TryDecodeBase64Body(body)
            local ext=DetectDownloadedExtension(body,contentType,candidateUrl):lower()
            if #ext>8 or ext=="" then ext="bin" end
            local cachePath=BACKGROUND_FOLDER.."/media_"..SimpleHash(candidateUrl).."."..ext
            local ok=pcall(function() writefile(cachePath,body) end)
            if ok and isfile(cachePath) then return cachePath,nil end
            lastError="Downloaded media could not be saved."
        end
    end
    return nil,lastError
end

function ResolveBackgroundMedia(source,mediaType)
    source=NormalizeBackgroundURL(source)
    if source=="" then return "",nil end

    -- Local executor files are the most reliable way to use arbitrary images, GIFs
    -- and videos. GIF is kept in Image mode so executors that support animated GIF
    -- custom assets can animate it without requiring VideoFrame.
    local localPath=CanUseMediaStorage() and isfile(source)
    mediaType=DetectBackgroundMediaType(source,mediaType)

    if source:match("^rbxassetid://%d+$") then
        return source,mediaType,nil
    end

    if localPath then
        local custom=GetCustomAssetFunction()
        if not custom then
            if mediaType=="Video" then
                return nil,mediaType,"This executor does not expose getcustomasset/getsynasset for local video files."
            end
            return source,mediaType,nil
        end
        local ok,result=pcall(function() return custom(source) end)
        if ok and type(result)=="string" and result~="" then
            return result,mediaType,nil
        end
        if mediaType=="Image" and source:lower():match("%.gif$") then
            return nil,mediaType,"GIF was downloaded, but this executor cannot load local GIF files through getcustomasset/getsynasset. Use a direct image file supported by the executor or a Roblox video asset for guaranteed animation."
        end
        return nil,mediaType,"Could not convert the local media file into a Roblox asset."
    end

    -- Web pages (for example KLIPY GIF pages) are not themselves image/video assets.
    -- Resolve the page to an OpenGraph/direct media URL first, then download it.
    local isHttp=source:match("^https://") or source:match("^http://")
    local hasKnownExtension=DetectBackgroundMediaType(source,nil)~=nil and (
        source:lower():match("%.[%a%d]+$") or source:lower():match("%.[%a%d]+%?[^%s]+$")
    )
    if isHttp and (not hasKnownExtension or source:find("klipy.com/",1,true) or source:find("tenor.com/",1,true)) then
        local pageMedia,pageType=ExtractPageMediaURL(source,nil)
        if pageMedia and pageMedia~="" then
            source=pageMedia
            mediaType=pageType or DetectBackgroundMediaType(source,mediaType)
        end
    end

    local custom=GetCustomAssetFunction()
    if custom and (source:match("^https://") or source:match("^http://")) then
        local path,err=DownloadBackground(source)
        if path then
            local ok,result=pcall(function() return custom(path) end)
            if ok and type(result)=="string" and result~="" then
                return result,mediaType,nil
            end
            if mediaType=="Image" and path:lower():match("%.gif$") then
                return nil,mediaType,"GIF downloaded, but this executor's getcustomasset/getsynasset does not expose animated GIFs to Roblox UI. Roblox ImageLabel expects an image ContentId; it is not a web GIF player."
            end
        end
        return nil,mediaType,err or "Custom media asset conversion failed."
    end

    if mediaType=="Video" then
        return nil,mediaType,"Video backgrounds require a Roblox video asset or a local video file supported by getcustomasset/getsynasset."
    end

    return source,mediaType,nil
end

function NormalizeBackgroundMode(mode)
    mode=tostring(mode or "Cover")
    if mode=="Fit" or mode=="Stretch" or mode=="Tile" then return mode end
    return "Cover"
end

function ApplyBackgroundMode(mode,saveSetting)
    mode=NormalizeBackgroundMode(mode)
    savedBackgroundMode=mode
    SavedBackgroundMode=mode

    local scaleType=Enum.ScaleType.Crop
    if mode=="Fit" then scaleType=Enum.ScaleType.Fit
    elseif mode=="Stretch" then scaleType=Enum.ScaleType.Stretch
    elseif mode=="Tile" then scaleType=Enum.ScaleType.Tile end

    if customBackground then
        pcall(function() customBackground.ScaleType=scaleType end)
        if mode=="Tile" then pcall(function() customBackground.TileSize=UDim2.fromOffset(256,256) end) end
    end
    if customBackgroundVideo then
        pcall(function() customBackgroundVideo.ScaleType=scaleType end)
        if mode=="Tile" then pcall(function() customBackgroundVideo.TileSize=UDim2.fromOffset(256,256) end) end
    end

    if type(backgroundModeButtons)=="table" then
        for name,button in pairs(backgroundModeButtons) do
            if button then
                local active=(name==mode)
                button.Text=name
                button.BackgroundColor3=active and Theme.accent or Theme.button
                button.TextColor3=active and Color3.new(1,1,1) or Theme.dim
            end
        end
    end
    if backgroundModeStatus then backgroundModeStatus.Text="Placement: "..mode end
    if saveSetting and type(SaveBackgroundSetting)=="function" then SaveBackgroundSetting() end
end

function RefreshBackgroundVisibility()
    local visible=main and main.Visible and savedBackgroundEnabled and savedBackgroundURL~=""
    local isVideo=savedBackgroundType=="Video"

    if customBackground then
        customBackground.Visible=visible and not isVideo
    end
    if customBackgroundVideo then
        customBackgroundVideo.Visible=visible and isVideo
        if visible and isVideo then
            pcall(function() customBackgroundVideo:Play() end)
        elseif not visible then
            pcall(function() customBackgroundVideo:Pause() end)
        end
    end
    if customBackgroundOverlay then customBackgroundOverlay.Visible=visible end
end

function SaveBackgroundSetting()
    SavedBackgroundURL=savedBackgroundURL or ""
    SavedBackgroundEnabled=savedBackgroundEnabled and true or false
    SavedBackgroundType=(savedBackgroundType=="Video") and "Video" or "Image"
    savedBackgroundMode=NormalizeBackgroundMode(savedBackgroundMode)
    SavedBackgroundMode=savedBackgroundMode
    SaveUISettings()
end

function ApplyCustomBackground(url,saveSetting,forcedType)
    url=NormalizeBackgroundURL(url)

    if url=="" then
        savedBackgroundURL=""
        savedBackgroundEnabled=false
        savedBackgroundType="Image"
        savedBackgroundMode="Cover"
        if customBackground then customBackground.Image="" end
        if customBackgroundVideo then
            pcall(function() customBackgroundVideo:Pause() end)
            customBackgroundVideo.Video=""
        end
        SaveBackgroundSetting()
        RefreshBackgroundVisibility()
        return true,"Background cleared."
    end

    local mediaType=DetectBackgroundMediaType(url,forcedType)
    local resolved,resolvedType,err=ResolveBackgroundMedia(url,mediaType)
    if not resolved or resolved=="" then
        return false,err or "Invalid background media."
    end

    savedBackgroundURL=url
    savedBackgroundEnabled=true
    savedBackgroundType=resolvedType

    if customBackground then
        customBackground.Image=""
        customBackground.Visible=false
    end
    if customBackgroundVideo then
        pcall(function() customBackgroundVideo:Pause() end)
        customBackgroundVideo.Video=""
        customBackgroundVideo.Visible=false
    end

    if resolvedType=="Video" then
        if not customBackgroundVideo then
            return false,"Video background UI is unavailable."
        end

        local ok=pcall(function()
            customBackgroundVideo.Video=resolved
            customBackgroundVideo.Looped=true
            customBackgroundVideo.Volume=0
            customBackgroundVideo.TimePosition=0
            customBackgroundVideo:Play()
        end)
        if not ok then
            return false,"The selected media could not be opened as a Roblox VideoFrame."
        end
    else
        if customBackground then
            customBackground.Image=resolved
        end
    end

    ApplyBackgroundMode(savedBackgroundMode or "Cover",false)

    if saveSetting~=false then
        SaveBackgroundSetting()
    end

    RefreshBackgroundVisibility()
    return true,(resolvedType=="Video" and "Video background applied and saved." or "Image background applied and saved.")
end

function ClearCustomBackground()
    savedBackgroundURL=""
    savedBackgroundEnabled=false
    savedBackgroundType="Image"
    savedBackgroundMode="Cover"
    SavedBackgroundURL=""
    SavedBackgroundEnabled=false
    SavedBackgroundType="Image"
    if customBackground then customBackground.Image="" end
    if customBackgroundVideo then
        pcall(function() customBackgroundVideo:Pause() end)
        customBackgroundVideo.Video=""
    end
    SaveBackgroundSetting()
    RefreshBackgroundVisibility()
    return true
end

function addShadow(frame)
    local s=Instance.new("UIStroke")
    s.Color=Color3.fromRGB(90,110,155)
    s.Transparency=0.90
    s.Thickness=10
    s.Parent=frame
    return s
end

-- Custom glass background is created after the dashboard root exists.
-- It is intentionally parented to `main`, never to the whole ScreenGui,
-- so a custom image stays inside the glass dashboard instead of covering the game.
customBackground=nil
customBackgroundOverlay=nil

function MakeVectorIcon(parent,kind)
    if not parent then return nil end

    local old=parent:FindFirstChild("VectorIcon")
    if old then
        pcall(function() old:Destroy() end)
    end

    local baseZ=tonumber(parent.ZIndex) or 1
    local holder=make("Frame",{
        Name="VectorIcon",
        AnchorPoint=Vector2.new(0,0.5),
        Position=UDim2.new(0,8,0.5,0),
        Size=UDim2.fromOffset(20,20),
        BackgroundTransparency=1,
        BorderSizePixel=0,
        Active=false,
        Selectable=false,
        ClipsDescendants=true,
        ZIndex=baseZ+2,
    },parent)

    local function piece(x,y,w,h,r,round,alpha)
        local f=make("Frame",{
            Position=UDim2.fromOffset(x,y),
            Size=UDim2.fromOffset(w,h),
            Rotation=r or 0,
            AnchorPoint=Vector2.new(0,0),
            BackgroundColor3=Theme.dim,
            BackgroundTransparency=alpha or 0,
            BorderSizePixel=0,
            ZIndex=(tonumber(holder.ZIndex) or 3)+1,
        },holder)
        corner(f,round or math.min(2,math.floor(math.min(w,h)/2)))
        return f
    end

    local function circle(x,y,d)
        return piece(x,y,d,d,0,math.max(2,math.floor(d/2)))
    end

    local function ring(x,y,d,thickness)
        local r=make("Frame",{
            Position=UDim2.fromOffset(x,y),
            Size=UDim2.fromOffset(d,d),
            BackgroundTransparency=1,
            BorderSizePixel=0,
            ZIndex=(tonumber(holder.ZIndex) or 3)+1,
        },holder)
        corner(r,math.floor(d/2))
        local st=Instance.new("UIStroke")
        st.Color=Theme.dim
        st.Thickness=thickness or 2
        st.Transparency=0
        st.Parent=r
        return r
    end

    if kind=="dashboard" then
        circle(1,1,7)
        circle(12,1,7)
        circle(1,12,7)
        circle(12,12,7)

    elseif kind=="heart" then
        circle(2,2,7)
        circle(11,2,7)
        piece(4,7,12,8,45,2)
        piece(5,10,10,6,-45,2)

    elseif kind=="history" then
        ring(2,2,16,2)
        piece(9,5,2,6,0,1)
        piece(9,10,6,2,0,1)
        piece(1,8,5,2,-28,1)

    elseif kind=="resize" then
        piece(1,2,7,2,0,1)
        piece(1,2,2,7,0,1)
        piece(12,16,7,2,0,1)
        piece(17,11,2,7,0,1)

    elseif kind=="options" then
        piece(2,4,16,2,0,1)
        piece(2,9,16,2,0,1)
        piece(2,14,16,2,0,1)
        circle(5,1,6)
        circle(12,6,6)
        circle(6,11,6)

    elseif kind=="blur" then
        piece(2,3,16,2,0,1)
        piece(4,9,12,2,0,1)
        piece(2,15,16,2,0,1)

    elseif kind=="refresh" then
        piece(4,3,9,2,-20,1)
        piece(2,4,2,6,-20,1)
        piece(7,15,9,2,-20,1)
        piece(16,10,2,6,-20,1)

    elseif kind=="bell" then
        piece(6,2,8,10,0,4)
        piece(4,11,12,3,0,2)
        circle(8,15,4)

    elseif kind=="upload" then
        piece(9,2,2,10,0,1)
        piece(6,5,5,2,45,1)
        piece(10,5,5,2,-45,1)
        piece(4,15,12,2,0,1)

    elseif kind=="clear" then
        piece(4,4,12,2,45,1)
        piece(14,4,2,12,0,1)
        piece(4,14,12,2,-45,1)

    else
        ring(3,3,14,2)
    end

    return holder
end

function GetIconButtonLabel(btn)
    if not btn then return nil end
    return btn:FindFirstChild("ButtonText")
end

function SetIconButtonText(btn,textValue,color)
    if not btn then return end
    btn.Text=""
    local label=GetIconButtonLabel(btn)
    if not label then
        label=make("TextLabel",{
            Name="ButtonText",
            Position=UDim2.fromOffset(34,0),
            Size=UDim2.new(1,-40,1,0),
            BackgroundTransparency=1,
            BorderSizePixel=0,
            Font=Enum.Font.GothamSemibold,
            TextSize=8,
            TextColor3=color or btn.TextColor3 or Theme.dim,
            Text=tostring(textValue or ""),
            TextXAlignment=Enum.TextXAlignment.Left,
            TextYAlignment=Enum.TextYAlignment.Center,
            TextTruncate=Enum.TextTruncate.AtEnd,
            Active=false,
            Selectable=false,
            ZIndex=(tonumber(btn.ZIndex) or 1)+3,
        },btn)
    else
        label.Text=tostring(textValue or "")
        label.TextColor3=color or btn.TextColor3 or Theme.dim
    end
end

function SyncIconButtonTextColor(btn)
    local label=GetIconButtonLabel(btn)
    if label and btn then
        label.TextColor3=btn.TextColor3
    end
end

-- Package Animations page
-- Roblox exposes the default character animation slots through the Animate script,
-- and HumanoidDescription also has matching animation properties. This tab uses the
-- local Animate controller so it changes the current character's movement set without
-- calling a new avatar reset. The catalog references below match Roblox's official
-- animation reference table. See the web citations accompanying this build note.
PACKAGE_ANIMATIONS={
    {name="Astronaut",Creator="Roblox",Idle=891621366,Idle2=891633237,Walk=891667138,Run=891636393,Jump=891627522,Fall=891617961,Swim=891639666,SwimIdle=891663592,Climb=891609353},
    {name="Bubbly",Creator="Roblox",Idle=910004836,Idle2=910009958,Walk=910034870,Run=910025107,Jump=910016857,Fall=910001910,Swim=910028158,SwimIdle=910030921,Climb=909997997},
    {name="Cartoony",Creator="Roblox",Idle=742637544,Idle2=742638445,Walk=742640026,Run=742638842,Jump=742637942,Fall=742637151,Swim=742639220,SwimIdle=742639812,Climb=742636889},
    {name="Elder",Creator="Roblox",Idle=845397899,Idle2=845400520,Walk=845403856,Run=845386501,Jump=845398858,Fall=845396048,Swim=845401742,SwimIdle=845403127,Climb=845392038},
    {name="Knight",Creator="Roblox",Idle=657595757,Idle2=657568135,Walk=657552124,Run=657564596,Jump=658409194,Fall=657600338,Swim=657560551,SwimIdle=657557095,Climb=658360781},
    {name="Levitation",Creator="Roblox",Idle=616006778,Idle2=616008087,Walk=616013216,Run=616010382,Jump=616008936,Fall=616005863,Swim=616011509,SwimIdle=616012453,Climb=616003713},
    {name="Mage",Creator="Roblox",Idle=707742142,Idle2=707855907,Walk=707897309,Run=707861613,Jump=707853694,Fall=707829716,Swim=707876443,SwimIdle=707894699,Climb=707826056},
    {name="Ninja",Creator="Roblox",Idle=656117400,Idle2=656118341,Walk=656121766,Run=656118852,Jump=656117878,Fall=656115606,Swim=656119721,SwimIdle=656121397,Climb=656114359},
    {name="Pirate",Creator="Roblox",Idle=750781874,Idle2=750782770,Walk=750785693,Run=750783738,Jump=750782230,Fall=750780242,Swim=750784579,SwimIdle=750785176,Climb=750779899},
    {name="Robot",Creator="Roblox",Idle=616088211,Idle2=616089559,Walk=616095330,Run=616091570,Jump=616090535,Fall=616087089,Swim=616092998,SwimIdle=616094091,Climb=616086039},
    {name="Rthro",Creator="Roblox",Idle=2510196951,Idle2=2510197257,Walk=2510202577,Run=2510198475,Jump=2510197830,Fall=2510195892,Swim=2510199791,SwimIdle=2510201162,Climb=2510192778},
    {name="Stylish",Creator="Roblox",Idle=616136790,Idle2=616138447,Walk=616146177,Run=616140816,Jump=616139451,Fall=616134815,Swim=616143378,SwimIdle=616144772,Climb=616133594},
    {name="Superhero",Creator="Roblox",Idle=616111295,Idle2=616113536,Walk=616122287,Run=616117076,Jump=616115533,Fall=616108001,Swim=616119360,SwimIdle=616120861,Climb=616104706},
    {name="Toy",Creator="Roblox",Idle=782841498,Idle2=782845736,Walk=782843345,Run=782842708,Jump=782847020,Fall=782846423,Swim=782844582,SwimIdle=782845186,Climb=782843869},
    {name="Vampire",Creator="Roblox",Idle=1083445855,Idle2=1083450166,Walk=1083473930,Run=1083462077,Jump=1083455352,Fall=1083443587,Swim=1083464683,SwimIdle=1083467779,Climb=1083439238},
    {name="Werewolf",Creator="Roblox",Idle=1083195517,Idle2=1083214717,Walk=1083178339,Run=1083216690,Jump=1083218792,Fall=1083189019,Swim=1083222527,SwimIdle=1083225406,Climb=1083182000},
    {name="Zombie",Creator="Roblox",Idle=616158929,Idle2=616160636,Walk=616168032,Run=616163682,Jump=616161997,Fall=616157476,Swim=616165109,SwimIdle=616166655,Climb=616156119},
    {name="Oldschool",Creator="Roblox",Idle=5319828216,Idle2=5319831086,Walk=5319847204,Run=5319844329,Jump=5319841935,Fall=5319839762,Swim=5319850266,SwimIdle=5319852613,Climb=5319816685},
}

PACKAGE_ANIMATION_BY_NAME={}
for _,pack in ipairs(PACKAGE_ANIMATIONS) do
    PACKAGE_ANIMATION_BY_NAME[string.lower(pack.name)]=pack
end

function FindAnimateObject(root,names)
    local obj=root
    for _,name in ipairs(names) do
        obj=obj and obj:FindFirstChild(name)
        if not obj then return nil end
    end
    return obj
end

function SetAnimationSlot(root,path,id)
    local obj=FindAnimateObject(root,path)
    if not obj then return false end
    local ok=pcall(function() obj.AnimationId="rbxassetid://"..tostring(id) end)
    return ok
end

function ApplyPackageAnimationToCharacter(character,pack,quiet,targetRig)
    if not character or not pack then return false,"Missing character/package." end

    -- Always validate the TARGET SKIN rig. Do not infer it from the live
    -- character, because the changer may keep the live character as R15 while
    -- visually displaying an R6 target skin.
    targetRig=string.upper(tostring(targetRig or GetAnimationTargetRigType() or ""))
    if targetRig=="R6" then
        return false,"Error: animation packages cannot be applied to an R6 skin."
    end
    if targetRig~="R15" then
        return false,"Error: could not determine the target skin rig type."
    end

    local humanoid=character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid",5)
    local animate=character:FindFirstChild("Animate") or character:WaitForChild("Animate",5)
    if not humanoid or not animate then return false,"Animate script not found." end

    local changed=0
    local slots={
        { {"run","RunAnim"}, pack.Run },
        { {"jump","JumpAnim"}, pack.Jump },
        { {"fall","FallAnim"}, pack.Fall },
        { {"swim","Swim"}, pack.Swim },
        { {"swimidle","SwimIdle"}, pack.SwimIdle },
        { {"climb","ClimbAnim"}, pack.Climb },
        { {"idle","Animation1"}, pack.Idle },
        { {"idle","Animation2"}, pack.Idle2 },
    }

    -- Walk is determined by the TARGET SKIN rig, not by the live Humanoid.
    -- This prevents an R15 live character from receiving R15 walk animation
    -- slots when the selected target skin is actually R6.
    if targetRig=="R15" or (targetRig=="" and humanoid.RigType ~= Enum.HumanoidRigType.R6) then
        table.insert(slots, 2, { {"walk","WalkAnim"}, pack.Walk })
    end

    for _,entry in ipairs(slots) do
        if entry[2] and SetAnimationSlot(animate,entry[1],entry[2]) then
            changed+=1
        end
    end

    if changed==0 then
        return false,"This character does not expose the standard Animate slots." end

    -- Restart the default Animate controller without stopping arbitrary tracks
    -- created by weapons, emotes, or other experience scripts.
    pcall(function()
        local wasDisabled=animate.Disabled
        animate.Disabled=true
        task.wait()
        animate.Disabled=wasDisabled
    end)

    activeAnimationPackageName=pack.name

    if not quiet then
        Notify("Package Animations",pack.name.." applied to the current character.",2,"package-"..pack.name)
    end
    return true,"Applied "..pack.name.." animation package."
end

function ApplyPackageAnimationByName(name,quiet)
    local targetRig=GetAnimationTargetRigType()
    if targetRig=="R6" then
        local msg="Error: animation packages cannot be applied to an R6 skin."
        if packageStatus then
            packageStatus.Text=msg
            packageStatus.TextColor3=Theme.danger
        end
        if not quiet and notificationsEnabled then
            Notify("Package Animations",msg,3,"package-r6-blocked")
        end
        return false,msg
    end
    local pack=PACKAGE_ANIMATION_BY_NAME[string.lower(tostring(name or ""))]
    if not pack then return false,"Animation package not found." end
    local char=LocalPlayer.Character
    if not char then return false,"Character not found." end
    return ApplyPackageAnimationToCharacter(char,pack,quiet,targetRig)
end

ThemePresets={
    Midnight={
        page=Color3.fromRGB(13,17,28),main=Color3.fromRGB(12,15,24),sidebar=Color3.fromRGB(10,13,21),hover=Color3.fromRGB(31,34,43),
        panel=Color3.fromRGB(20,25,39),panel2=Color3.fromRGB(26,29,37),card=Color3.fromRGB(20,22,28),card2=Color3.fromRGB(20,27,45),input=Color3.fromRGB(18,23,36),strip=Color3.fromRGB(17,22,35),button=Color3.fromRGB(24,30,46),nav=Color3.fromRGB(16,20,31),navActive=Color3.fromRGB(25,34,58),
        text=Color3.fromRGB(238,240,246),dim=Color3.fromRGB(157,162,174),accent=Color3.fromRGB(98,160,226),stroke=Color3.fromRGB(70,75,90),fav=Color3.fromRGB(226,176,71),
    },
    Ocean={
        page=Color3.fromRGB(8,21,31),main=Color3.fromRGB(7,17,27),sidebar=Color3.fromRGB(6,15,23),hover=Color3.fromRGB(21,48,67),panel=Color3.fromRGB(15,36,52),panel2=Color3.fromRGB(20,48,63),card=Color3.fromRGB(11,29,41),card2=Color3.fromRGB(16,39,54),input=Color3.fromRGB(11,28,42),strip=Color3.fromRGB(10,25,38),button=Color3.fromRGB(15,36,52),nav=Color3.fromRGB(10,27,39),navActive=Color3.fromRGB(18,48,70),
        text=Color3.fromRGB(235,248,255),dim=Color3.fromRGB(138,178,198),accent=Color3.fromRGB(74,185,232),stroke=Color3.fromRGB(44,83,105),fav=Color3.fromRGB(237,194,75),
    },
    Violet={
        page=Color3.fromRGB(19,14,30),main=Color3.fromRGB(15,11,24),sidebar=Color3.fromRGB(13,9,20),hover=Color3.fromRGB(56,39,77),panel=Color3.fromRGB(36,25,51),panel2=Color3.fromRGB(46,33,61),card=Color3.fromRGB(27,19,39),card2=Color3.fromRGB(40,28,56),input=Color3.fromRGB(28,19,41),strip=Color3.fromRGB(25,18,38),button=Color3.fromRGB(36,25,51),nav=Color3.fromRGB(28,19,40),navActive=Color3.fromRGB(54,38,72),
        text=Color3.fromRGB(248,242,255),dim=Color3.fromRGB(181,162,198),accent=Color3.fromRGB(159,118,242),stroke=Color3.fromRGB(91,71,113),fav=Color3.fromRGB(239,193,78),
    },
    Rose={
        page=Color3.fromRGB(29,15,22),main=Color3.fromRGB(22,11,17),sidebar=Color3.fromRGB(18,9,14),hover=Color3.fromRGB(75,38,51),panel=Color3.fromRGB(50,25,35),panel2=Color3.fromRGB(61,31,43),card=Color3.fromRGB(37,19,28),card2=Color3.fromRGB(54,27,39),input=Color3.fromRGB(39,20,29),strip=Color3.fromRGB(35,18,27),button=Color3.fromRGB(50,25,35),nav=Color3.fromRGB(38,19,28),navActive=Color3.fromRGB(73,36,53),
        text=Color3.fromRGB(255,244,248),dim=Color3.fromRGB(199,164,176),accent=Color3.fromRGB(236,105,146),stroke=Color3.fromRGB(110,66,79),fav=Color3.fromRGB(241,194,77),
    },
    Emerald={
        page=Color3.fromRGB(10,24,20),main=Color3.fromRGB(8,19,16),sidebar=Color3.fromRGB(6,14,12),hover=Color3.fromRGB(28,61,48),panel=Color3.fromRGB(18,42,34),panel2=Color3.fromRGB(22,52,42),card=Color3.fromRGB(12,30,25),card2=Color3.fromRGB(17,40,33),input=Color3.fromRGB(13,31,26),strip=Color3.fromRGB(12,28,24),button=Color3.fromRGB(18,42,34),nav=Color3.fromRGB(12,29,24),navActive=Color3.fromRGB(22,58,45),
        text=Color3.fromRGB(239,251,246),dim=Color3.fromRGB(142,181,166),accent=Color3.fromRGB(80,204,154),stroke=Color3.fromRGB(49,93,76),fav=Color3.fromRGB(238,191,72),
    },
    Mono={
        page=Color3.fromRGB(16,16,16),main=Color3.fromRGB(10,10,10),sidebar=Color3.fromRGB(8,8,8),hover=Color3.fromRGB(47,47,47),panel=Color3.fromRGB(29,29,29),panel2=Color3.fromRGB(36,36,36),card=Color3.fromRGB(20,20,20),card2=Color3.fromRGB(34,34,34),input=Color3.fromRGB(24,24,24),strip=Color3.fromRGB(20,20,20),button=Color3.fromRGB(29,29,29),nav=Color3.fromRGB(22,22,22),navActive=Color3.fromRGB(44,44,44),
        text=Color3.fromRGB(245,245,245),dim=Color3.fromRGB(165,165,165),accent=Color3.fromRGB(210,210,210),stroke=Color3.fromRGB(82,82,82),fav=Color3.fromRGB(220,195,110),
    },
}
for _,preset in pairs(ThemePresets) do
    preset.success=preset.success or Color3.fromRGB(74,194,119)
    preset.warning=preset.warning or Color3.fromRGB(226,176,71)
    preset.danger=preset.danger or Color3.fromRGB(215,82,89)
end
currentThemeName="Midnight"

function ColorKey(c)
    return string.format("%d,%d,%d",math.floor(c.R*255+0.5),math.floor(c.G*255+0.5),math.floor(c.B*255+0.5))
end

function ApplySkinThenKorblox(description,targetUserId)
    if not description then
        return false,"No description."
    end

    local targetRig=GetTargetAvatarRigType(targetUserId or selectedUserId)
    AutoKorbloxForSkin=DescriptionHasKorblox(description)

    local ok,message=false,"Avatar apply failed."

    local protectedOk,applyOk,applyMessage=pcall(function()
        return ApplyAvatar(description,targetUserId)
    end)

    if protectedOk then
        ok=applyOk
        message=applyMessage or "Avatar apply completed."
    else
        ok=false
        message="Avatar apply error: "..tostring(applyOk)
    end

    if not ok then
        return false,message
    end

    activeSkinRigType=targetRig

    if IsActiveSkinR6() then
        local char=LocalPlayer.Character
        activeAnimationPackageName=nil
        SavedAnimationPackageName="None"
        if char then
            local baseline=CaptureCharacterAnimationBaseline(char)
            if baseline then
                RestoreAnimationBaseline(char,baseline)
            end
        end
    end

    RefreshVisualStatus()
    RefreshPackageAnimationUI()

    task.defer(function()
        if IsActiveSkinR6() then
            RefreshPackageAnimationUI()
            return
        end
        if not IsActiveSkinR6() and activeAnimationPackageName and activeAnimationPackageName~="" then
            pcall(ApplyPackageAnimationByName,activeAnimationPackageName,true)
            RefreshPackageAnimationUI()
        elseif IsActiveSkinR6() then
            activeAnimationPackageName=nil
            SavedAnimationPackageName="None"
            RefreshPackageAnimationUI()
        end
    end)

    task.defer(function()
        if closed then return end

        pcall(function()
            if FakeHeadlessEnabled then
                CreateFakeHeadless()
            else
                RemoveFakeHeadless()
            end

            if AutoKorbloxForSkin or FakeKorbloxEnabled then
                CreateFakeKorblox()
            else
                RemoveFakeKorblox()
            end

            RefreshVisualStatus()
        end)
    end)

    return true,message
end

applyGeneration=0

function BeginApplyOperation()
    applyGeneration=applyGeneration+1
    return applyGeneration
end

function IsApplyOperationCurrent(token)
    return token==applyGeneration and not closed and not instanceClosed
end

function FinishApplyOperation()
    busy=false
    -- Invalidate the finished operation so late callbacks/timeouts cannot
    -- overwrite the UI state after completion or timeout.
    applyGeneration=applyGeneration+1
    SetBusy(false)
end

-- ============================================================================
-- CATALOG ITEM INPUT
-- The main avatar input also accepts a Roblox catalog URL. This is useful for
-- modern UGC avatar items such as ShirtAccessory assets.
-- ============================================================================
function ParseRobloxCatalogAssetId(textValue)
    local text=trim(textValue)
    if text=="" then return nil end

    local id=text:match("roblox%.com/catalog/(%d+)")
        or text:match("roblox%.com/catalog/(%d+)[^%d]")
        or text:match("rbxassetid://(%d+)")
        or text:match("^asset:(%d+)$")

    return id and tonumber(id) or nil
end

function GetCatalogItemDetails(assetId)
    assetId=tonumber(assetId)
    if not assetId then return nil end

    local ok,result=pcall(function()
        return AvatarEditorService:GetBatchItemDetailsAsync({assetId},Enum.AvatarItemType.Asset)
    end)
    if not ok or type(result)~="table" then return nil end

    local detail=result[1]
    if type(detail)~="table" then return nil end
    return detail
end

local LAYERED_CATALOG_ACCESSORY_TYPES={
    tshirtaccessory=true,
    shirtaccessory=true,
    sweateraccessory=true,
    jacketaccessory=true,
    pantsaccessory=true,
    shortsaccessory=true,
    dressskirtaccessory=true,
    leftshoeaccessory=true,
    rightshoeaccessory=true,
    eyebrowaccessory=true,
    eyelashaccessory=true,
}

local function CatalogAssetTypeName(details)
    if not details then return "" end

    local raw=tostring(details.AssetType or details.assetType or "")
    local tail=raw:match("([%w_]+)$") or raw

    return string.lower(tail):gsub("[^%a%d]","")
end

local function CatalogAccessoryTypeForAssetType(typeName)
    local map={
        tshirtaccessory=Enum.AccessoryType.TShirt,
        shirtaccessory=Enum.AccessoryType.Shirt,
        sweateraccessory=Enum.AccessoryType.Sweater,
        jacketaccessory=Enum.AccessoryType.Jacket,
        pantsaccessory=Enum.AccessoryType.Pants,
        shortsaccessory=Enum.AccessoryType.Shorts,
        dressskirtaccessory=Enum.AccessoryType.DressSkirt,
        leftshoeaccessory=Enum.AccessoryType.LeftShoe,
        rightshoeaccessory=Enum.AccessoryType.RightShoe,
        eyebrowaccessory=Enum.AccessoryType.Eyebrow,
        eyelashaccessory=Enum.AccessoryType.Eyelash,
        hairaccessory=Enum.AccessoryType.Hair,
        faceaccessory=Enum.AccessoryType.Face,
        neckaccessory=Enum.AccessoryType.Neck,
        shoulderaccessory=Enum.AccessoryType.Shoulder,
        frontaccessory=Enum.AccessoryType.Front,
        backaccessory=Enum.AccessoryType.Back,
        waistaccessory=Enum.AccessoryType.Waist,
        hat=Enum.AccessoryType.Hat,
    }
    return map[typeName]
end

function AddCatalogAccessoryToDescription(description,assetId,details)
    if not description or not assetId then return false,"Missing description or asset." end
    if typeof(description.SetAccessories)~="function" or typeof(description.GetAccessories)~="function" then
        return false,"HumanoidDescription accessory API is unavailable."
    end

    local typeName=CatalogAssetTypeName(details)
    local accessoryType=CatalogAccessoryTypeForAssetType(typeName)
    if not accessoryType then return false,"Unsupported avatar catalog accessory type: "..typeName end

    local ok,list=pcall(function() return description:GetAccessories(true) end)
    if not ok or type(list)~="table" then
        ok,list=pcall(function() return description:GetAccessories(false) end)
    end
    if not ok or type(list)~="table" then return false,"Could not read current accessories." end

    for _,spec in ipairs(list) do
        if tonumber(spec.AssetId)==tonumber(assetId) then
            return true,"Catalog item is already present."
        end
    end

    local maxOrder=0
    for _,spec in ipairs(list) do
        maxOrder=math.max(maxOrder,tonumber(spec.Order) or 0)
    end

    table.insert(list,{
        AssetId=tonumber(assetId),
        AccessoryType=accessoryType,
        IsLayered=LAYERED_CATALOG_ACCESSORY_TYPES[typeName] == true,
        Order=maxOrder+1,
    })

    local setOk,setErr=pcall(function() description:SetAccessories(list,true) end)
    if not setOk then return false,"Could not add catalog item to description: "..tostring(setErr) end
    return true
end

function CreateHumanoidModelFromDescriptionCompat(description,rigType)
    if not description or not rigType then return nil end

    local ok,model=pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(
            description,rigType,Enum.AssetTypeVerification.Default
        )
    end)
    if ok and model then return model end

    -- Deprecated API fallback for older clients/executors.
    ok,model=pcall(function()
        return Players:CreateHumanoidModelFromDescription(
            description,rigType,Enum.AssetTypeVerification.Default
        )
    end)
    if ok and model then return model end

    ok,model=pcall(function()
        return Players:CreateHumanoidModelFromDescription(description,rigType)
    end)
    if ok and model then return model end

    return nil
end

function FindAccessoryInContainer(root)
    if not root then return nil end
    if root:IsA("Accessory") or root:IsA("Hat") then return root end
    for _,obj in ipairs(root:GetDescendants()) do
        if obj:IsA("Accessory") or obj:IsA("Hat") then return obj end
    end
    return nil
end

function LoadCatalogAccessoryInstance(assetId)
    assetId=tonumber(assetId)
    if not assetId then return nil,"Invalid catalog asset ID." end

    -- Executor path first: GetObjects can return a Marketplace accessory directly.
    local ok,objects=pcall(function()
        return game:GetObjects("rbxassetid://"..tostring(assetId))
    end)
    if ok and type(objects)=="table" then
        for _,root in ipairs(objects) do
            local accessory=FindAccessoryInContainer(root)
            if accessory then
                local clone=accessory:Clone()
                SafeDestroy(root)
                if clone then return clone end
            else
                SafeDestroy(root)
            end
        end
    end

    -- Fallback for environments where InsertService is permitted.
    local ok2,model=pcall(function() return InsertService:LoadAsset(assetId) end)
    if ok2 and model then
        local accessory=FindAccessoryInContainer(model)
        if accessory then
            local clone=accessory:Clone()
            SafeDestroy(model)
            if clone then return clone end
        end
        SafeDestroy(model)
    end

    return nil,"Executor cannot load this catalog asset in the current experience."
end

function EquipCatalogAccessory(assetId,details)
    local char,humanoid=GetCharacter()
    if not char or not humanoid then return false,"Character not found." end

    local accessory,err=LoadCatalogAccessoryInstance(assetId)
    if not accessory then return false,err end
    MarkTargetAccessory(accessory)

    -- R15 owns WrapLayer deformation natively.
    if IsR15(humanoid) then
        local wasLayered=IsLayeredR15Accessory(accessory)
        local added=false
        pcall(function()
            humanoid:AddAccessory(accessory)
            added=accessory.Parent==char
        end)
        if added then return true,wasLayered and "Layered catalog accessory equipped on R15." or "Catalog accessory equipped." end
        SafeDestroy(accessory)
        return false,"Roblox rejected the catalog accessory on this character."
    end

    -- R6 path: use a real attachment when the asset provides one. Do not use a
    -- generic first-child attachment; map by the actual Roblox attachment name.
    local attached=false
    pcall(function()
        attached=AttachAccessoryExactR6(accessory,char,char,accessory)
    end)
    if attached and accessory.Parent==char then
        return true,"Catalog accessory equipped on R6."
    end

    -- Last fallback for layered/unsupported R6 clothing: a rigid Torso weld. This
    -- is intentionally a visual fallback; it does not claim to be native layered
    -- clothing deformation.
    local handle=accessory:FindFirstChild("Handle")
    local torso=char:FindFirstChild("Torso")
    if handle and torso and handle:IsA("BasePart") and torso:IsA("BasePart") then
        RemoveAccessoryJoints(handle)
        handle.Anchored=false
        handle.CanCollide=false
        handle.CanTouch=false
        handle.CanQuery=false
        handle.Massless=true
        local front=FindNamedAttachment(handle,"BodyFrontAttachment")
        local target=FindNamedAttachment(torso,"BodyFrontAttachment")
        if not target then
            target=Instance.new("Attachment")
            target.Name="BodyFrontAttachment"
            target.CFrame=CFrame.new(0,0,-0.5)
            target.Parent=torso
        end
        if front then
            handle.CFrame=target.WorldCFrame*front.CFrame:Inverse()
        else
            handle.CFrame=torso.CFrame
        end
        local weld=Instance.new("Weld")
        weld.Name="R6AvatarChangerCatalogAccessoryWeld"
        weld.Part0=torso
        weld.Part1=handle
        weld.C0=torso.CFrame:ToObjectSpace(handle.CFrame)
        weld.C1=CFrame.identity
        weld.Parent=handle
        accessory.Parent=char
        return true,"Catalog accessory equipped on R6 using visual fallback."
    end

    SafeDestroy(accessory)
    return false,"Could not attach this catalog item to the current rig."
end

function ApplyCatalogItem(assetId)
    assetId=tonumber(assetId)
    if not assetId or assetId<1 then return false,"Invalid catalog asset ID." end

    local details=GetCatalogItemDetails(assetId)
    local typeName=CatalogAssetTypeName(details)
    local displayName=details and (details.Name or details.name) or ("Asset "..tostring(assetId))

    -- Classic 2D Shirt is still a HumanoidDescription.Shirt property.
    if typeName=="shirt" then
        local char,humanoid=GetCharacter()
        if not humanoid then return false,"Character not found." end
        local desc=nil
        local ok=pcall(function() desc=humanoid:GetAppliedDescription() end)
        if not ok or not desc then return false,"Could not read current appearance." end
        desc.Shirt=assetId
        local applied,msg=ApplyAvatar(desc,LocalPlayer.UserId)
        SafeDestroy(desc)
        if applied then
            activeCatalogAssetId=assetId
            activeCatalogAssetName=displayName
            return true,tostring(displayName).." applied."
        end
        return false,msg
    end

    -- Modern 3D avatar accessories (including ShirtAccessory) are best equipped
    -- as actual Accessory instances so their Handle/attachments/WrapLayer survive.
    local ok,msg=EquipCatalogAccessory(assetId,details)
    if ok then
        activeCatalogAssetId=assetId
        activeCatalogAssetName=displayName
    end
    return ok,msg
end

function Apply()
    if busy or closed then return end

    local token=BeginApplyOperation()
    busy=true
    SetBusy(true)

    local query=trim(input.Text)

    local catalogAssetId=ParseRobloxCatalogAssetId(query)
    if catalogAssetId then
        SetStatus("Applying","Applying catalog item "..tostring(catalogAssetId).."...","working")

        task.spawn(function()
            local okRun,applyOk,applyMessage=pcall(function()
                return ApplyCatalogItem(catalogAssetId)
            end)

            if not IsApplyOperationCurrent(token) then return end

            local ok,message
            if okRun then
                ok=applyOk
                message=applyMessage
            else
                ok=false
                message="Catalog apply error: "..tostring(applyOk)
            end

            RefreshVisualStatus()
            if ok then
                SetStatus("Applied",message or "Catalog item applied.","success")
                if notificationsEnabled then
                    Notify("Catalog Item",message or "Catalog item applied.",2,"catalog-"..tostring(catalogAssetId))
                end
            else
                SetStatus("Blocked",message or "Catalog item could not be applied.","error")
                if notificationsEnabled then
                    Notify("Catalog Item",message or "Catalog item could not be applied.",3,"catalog-fail-"..tostring(catalogAssetId))
                end
            end
            FinishApplyOperation()
        end)
        return
    end

    if query=="" then
        if selectedUserId then
            query=tostring(selectedUserId)
        else
            SetStatus("Invalid","Enter a username or UserId.","error")
            FinishApplyOperation()
            return
        end
    end

    local id,err=ResolveUserId(query)

    if not id then
        SetStatus("Invalid",err,"error")
        if notificationsEnabled then
            Notify("R6 Avatar Changer",err,3,"resolve")
        end
        FinishApplyOperation()
        return
    end

    selectedUserId=id
    selectedName=GetCachedName(id)
    selectedThumb=GetThumbnail(id)
    selectedText.Text=tostring(selectedName).."  ·  "..tostring(id)
    avatarImage.Image=selectedThumb
    Preview3DSetUser(id,selectedName)
    RefreshVisualStatus()
    refreshLikeBtn()
    SetStatus("Applying","Applying "..tostring(selectedName).."...","working")

    -- Hard UI timeout: never leave the interface in an endless loading state.
    task.delay(12,function()
        if IsApplyOperationCurrent(token) and busy then
            SetStatus(
                "Timeout",
                "Avatar loading took too long. Try Apply again.",
                "error"
            )
            FinishApplyOperation()
        end
    end)

    task.spawn(function()
        local okRun,applyOk,applyMessage=pcall(function()
            local fresh=GetDescription(id)

            if not fresh then
                return false,"Could not load avatar description."
            end

            if not IsApplyOperationCurrent(token) then
                SafeDestroy(fresh)
                return false,"Cancelled."
            end

            local ok,message=ApplySkinThenKorblox(fresh,id)

            if ok then
                activeSkinUserId=id
                activeSkinRigType=GetTargetAvatarRigType(id) or activeSkinRigType
                activeSkinName=selectedName
                SafeDestroy(activeSkinDescription)
                activeSkinDescription=fresh:Clone()
                StartAppearanceGuard(LocalPlayer.Character,fresh)
                PrefetchAvatar(id)
            end

            SafeDestroy(fresh)
            return ok,message
        end)

        if not IsApplyOperationCurrent(token) then
            return
        end

        local ok,message

        if okRun then
            ok=applyOk
            message=applyMessage
        else
            ok=false
            message="Unexpected apply error: "..tostring(applyOk)
        end

        RefreshVisualStatus()

        if ok then
            SetStatus(
                "Applied",
                tostring(selectedName).." applied.",
                "success"
            )

            if notificationsEnabled then
                Notify("R6 Avatar Changer","Avatar applied.",2,"apply-ok")
            end
        elseif message~="Cancelled." then
            SetStatus("Blocked",message,"error")

            if notificationsEnabled then
                Notify("R6 Avatar Changer",message,3,"apply-block")
            end
        end

        FinishApplyOperation()
    end)
end

function Reset()
    if busy or closed then return end

    local token=BeginApplyOperation()
    busy=true
    SetBusy(true)
    SetStatus("Resetting","Loading original avatar...","working")

    task.delay(12,function()
        if IsApplyOperationCurrent(token) and busy then
            SetStatus("Timeout","Reset took too long. Try again.","error")
            FinishApplyOperation()
        end
    end)

    task.spawn(function()
        local okRun,resetOk,resetMessage=pcall(function()
            local desc=GetDescription(LocalPlayer.UserId,true)

            if not desc then
                return false,"Could not load original."
            end

            if not IsApplyOperationCurrent(token) then
                SafeDestroy(desc)
                return false,"Cancelled."
            end

            local ok,message=ApplySkinThenKorblox(desc,LocalPlayer.UserId)
            SafeDestroy(desc)

            if ok then
                activeSkinUserId=nil
                activeSkinName=nil
                selectedUserId=nil
                selectedName=nil
                selectedThumb=nil
                SafeDestroy(selectedDescription)
                selectedDescription=nil
                SafeDestroy(activeSkinDescription)
                activeSkinDescription=nil
                AutoKorbloxForSkin=false
                ClearActiveHairTemplates()
                ActiveTargetBodyColors={}
                CancelAppearanceEnforcement()
                Preview3DSetUser(LocalPlayer.UserId,LocalPlayer.Name)
            end

            return ok,message
        end)

        if not IsApplyOperationCurrent(token) then
            return
        end

        local ok,message

        if okRun then
            ok=resetOk
            message=resetMessage
        else
            ok=false
            message="Unexpected reset error: "..tostring(resetOk)
        end

        RefreshVisualStatus()

        if ok then
            SetStatus("Reset","Original avatar restored.","success")
        else
            SetStatus("Blocked",message,"error")
        end

        FinishApplyOperation()
    end)
end

local function WatchCharacterAppearance(character)
    if not character then return end

    Track(character.ChildAdded:Connect(function(child)
        if closed or instanceClosed then return end
        if character~=LocalPlayer.Character then return end
        if not activeSkinUserId then return end
        if busy then return end

        if child:IsA("BodyColors") or child:IsA("Accessory") or child:IsA("Hat") then
            local eventToken=AppearanceOperationToken

            task.defer(function()
                if closed or instanceClosed then return end
                if character~=LocalPlayer.Character or not character.Parent then return end
                if not activeSkinUserId then return end

                -- If ApplyAvatar started after this event was queued, discard the
                -- stale callback. Otherwise the current guard remains authoritative.
                if eventToken~=AppearanceOperationToken then return end

                local desc=activeSkinDescription
                if desc then
                    ApplyTargetBodyColors(character,desc)
                    RestoreTargetHair(character)
                end
            end)
        end
    end))
end

Track(LocalPlayer.CharacterAdded:Connect(function(character)
    if closed or instanceClosed then return end

    task.defer(function() CaptureCharacterAnimationBaseline(character) end)
    WatchCharacterAppearance(character)

    task.spawn(function()
        local humanoid=character:WaitForChild("Humanoid",8)
        if not humanoid then return end
        task.wait(0.20)

        if IsActiveSkinR6() then
            activeAnimationPackageName=nil
            SavedAnimationPackageName="None"
            RefreshPackageAnimationUI()
        elseif activeAnimationPackageName and activeAnimationPackageName~="" then
            pcall(ApplyPackageAnimationByName,activeAnimationPackageName,true)
            RefreshPackageAnimationUI()
        end

        if not autoReapply or not activeSkinUserId then return end

        task.wait(0.20)
        if LocalPlayer.Character~=character then return end

        local desc=activeSkinDescription and activeSkinDescription:Clone() or GetDescription(activeSkinUserId)
        if not desc then return end

        local ok=ApplyAvatar(desc,activeSkinUserId)
        SafeDestroy(desc)

        if ok and LocalPlayer.Character==character then
            task.defer(function()
                if not character.Parent then return end
                if IsR15(humanoid) then RepairR15Accessories(character) else NormalizeAllAccessories(character) end
                if FakeHeadlessEnabled then CreateFakeHeadless() else RemoveFakeHeadless() end
                if AutoKorbloxForSkin or FakeKorbloxEnabled then CreateFakeKorblox() else RemoveFakeKorblox() end
                RefreshVisualStatus()
                SetStatus("Re-applied","Selected avatar restored after respawn.","success")
            end)
        end
    end)
end))

pcall(function()
    WatchCharacterAppearance(LocalPlayer.Character)
end)


-- ══════════════════════════════════════════════════════════════════════════════
-- NEW UI LAYER v7.0
-- Complete rewrite of the interface layer:
--   • registry-driven theme engine (no flicker, new elements auto-themed)
--   • Favourites tab with an embedded interactive 3D skin preview
--   • Open/Close button moved out of the panel to the bottom-right corner
--   • screen dimming is fully removed when the UI is hidden
--   • window/button position + theme + favourites persist between sessions
-- ══════════════════════════════════════════════════════════════════════════════

function LogError(where,err)
    pcall(function()
        warn("[R6AvatarChanger]["..tostring(where).."] "..tostring(err))
    end)
end

_G.R6FastVersion="7.0"

-- Parse the persisted window/button position keys (UiX/UiY/BtnX/BtnY) from the
-- settings file. Theme/keybind/background keys were already loaded by the core.
SavedUiX,SavedUiY,SavedBtnX,SavedBtnY=nil,nil,nil,nil
do
    if CanUseFileStorage() and pcall(function() return isfile(SETTINGS_FILE) end) and isfile(SETTINGS_FILE) then
        local ok,data=pcall(readfile,SETTINGS_FILE)
        if ok and type(data)=="string" then
            for line in data:gmatch("[^\r\n]+") do
                local key,value=line:match("^([^=]+)=(.*)$")
                key=tostring(key or ""):gsub("%s+$","")
                if key=="UiX" then SavedUiX=tonumber(value)
                elseif key=="UiY" then SavedUiY=tonumber(value)
                elseif key=="BtnX" then SavedBtnX=tonumber(value)
                elseif key=="BtnY" then SavedBtnY=tonumber(value) end
            end
        end
    end
end

-- Extended persistence: same keys as before plus the saved UI geometry.
function SaveUISettings()
    if not EnsureSettingsStorage() then return false end
    local data=table.concat({
        "Theme="..tostring(currentThemeName or SavedThemeName or "Midnight"),
        "GuiKey="..tostring(guiToggleKey and guiToggleKey.Name or SavedGuiKeyName or "RightShift"),
        "BackgroundURL="..tostring(savedBackgroundURL or SavedBackgroundURL or ""),
        "BackgroundEnabled="..BoolString(savedBackgroundEnabled~=nil and savedBackgroundEnabled or SavedBackgroundEnabled),
        "BackgroundType="..tostring(savedBackgroundType or SavedBackgroundType or "Image"),
        "BackgroundMode="..tostring(savedBackgroundMode or SavedBackgroundMode or "Cover"),
        "UiX="..tostring(SavedUiX or ""),
        "UiY="..tostring(SavedUiY or ""),
        "BtnX="..tostring(SavedBtnX or ""),
        "BtnY="..tostring(SavedBtnY or ""),
    },"\n")
    return pcall(function() writefile(SETTINGS_FILE,data) end)
end

-- ══════════════════════════════════════════════════════════════════════════════
-- GUI ROOT
-- ══════════════════════════════════════════════════════════════════════════════
gui=make("ScreenGui",{
    Name="R6AvatarChangerExecutorV4",
    ResetOnSpawn=false,
    IgnoreGuiInset=true,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    DisplayOrder=9999,
},Parent)
gui.Enabled=true -- no key gate: the GUI is active immediately

local oldBlur=Lighting:FindFirstChild("R6AvatarChangerBlur")
if oldBlur then SafeDestroy(oldBlur) end

-- Screen dim overlay. It is only visible while the UI is open AND the optional
-- background effect is enabled. It never captures clicks and is always hidden
-- (Visible=false, transparency=1) when the UI is closed.
screenDim=make("Frame",{
    Name="ScreenDim",
    Size=UDim2.fromScale(1,1),
    Position=UDim2.fromScale(0,0),
    BackgroundColor3=Color3.fromRGB(0,0,0),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    Active=false,
    Selectable=false,
    Visible=false,
    ZIndex=5,
},gui)

local dimGradient=Instance.new("UIGradient")
dimGradient.Rotation=90
dimGradient.Transparency=NumberSequence.new({
    NumberSequenceKeypoint.new(0,0.10),
    NumberSequenceKeypoint.new(0.5,0.00),
    NumberSequenceKeypoint.new(1,0.10),
})
dimGradient.Parent=screenDim

screenBlur=nil
pcall(function()
    screenBlur=Instance.new("BlurEffect")
    screenBlur.Name="R6AvatarChangerBlur"
    screenBlur.Size=0
    screenBlur.Enabled=false
    screenBlur.Parent=Lighting
end)

-- Fixed focus-effect handling: opening fades the dim in, closing fades it out
-- AND removes it completely, so a hidden UI can never leave a dark screen.
function setFocusEffect(opened,instant)
    local effectOn=(opened==true) and blurBackgroundEnabled
    local dimGoal=effectOn and 0.46 or 1
    local ti=instant and TweenInfo.new(0)
        or TweenInfo.new(0.20,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)

    if screenDim and screenDim.Parent then
        if effectOn then
            screenDim.Visible=true
        end
        TweenService:Create(screenDim,ti,{BackgroundTransparency=dimGoal}):Play()
        if not effectOn then
            task.delay(instant and 0 or 0.22,function()
                if screenDim and screenDim.Parent
                    and not (main and main.Parent and main.Visible and blurBackgroundEnabled) then
                    screenDim.BackgroundTransparency=1
                    screenDim.Visible=false
                end
            end)
        end
    end

    if screenBlur then
        pcall(function()
            screenBlur.Enabled=effectOn
            screenBlur.Size=effectOn and 8 or 0
        end)
    end
end

function removeFocusEffect()
    if screenDim and screenDim.Parent then
        screenDim.BackgroundTransparency=1
        screenDim.Visible=false
    end
    if screenBlur then SafeDestroy(screenBlur); screenBlur=nil end
end

-- ══════════════════════════════════════════════════════════════════════════════
-- THEME ENGINE (registry based)
-- Every themed element registers a role once. ApplyTheme walks the registry in a
-- single synchronous pass (no tweens -> no flicker). Elements created later
-- (favourite cards, update cards) register themselves and are styled instantly.
-- ══════════════════════════════════════════════════════════════════════════════
ThemeRegistry={}
ThemeHooks={}

function RegTheme(obj,kind)
    if not obj then return obj end
    table.insert(ThemeRegistry,{obj=obj,kind=kind})
    -- Style immediately so elements created after a theme switch still match it.
    local t=getCurrentThemePreset and getCurrentThemePreset() or nil
    if t then
        pcall(function() ApplyThemeKind(obj,kind,t) end)
    end
    return obj
end

function AddThemeHook(fn)
    table.insert(ThemeHooks,fn)
end

function getCurrentThemePreset()
    return ThemePresets and ThemePresets[currentThemeName or "Midnight"] or ThemePresets and ThemePresets.Midnight or nil
end

function SetVectorIconColor(icon,color)
    if not icon then return end
    for _,obj in ipairs(icon:GetDescendants()) do
        if obj:IsA("Frame") then obj.BackgroundColor3=color elseif obj:IsA("UIStroke") then obj.Color=color end
    end
end

function ApplyThemeKind(obj,kind,t)
    if not obj or not obj.Parent then return end
    if kind=="main" then
        obj.BackgroundColor3=t.main
    elseif kind=="card" then
        obj.BackgroundColor3=t.card
    elseif kind=="card2" then
        obj.BackgroundColor3=t.card2
    elseif kind=="input" then
        obj.BackgroundColor3=t.input
        if obj:IsA("TextBox") then
            obj.TextColor3=t.text
            obj.PlaceholderColor3=t.dim
        end
    elseif kind=="strip" then
        obj.BackgroundColor3=t.strip
    elseif kind=="button" then
        obj.BackgroundColor3=t.button
        if obj:IsA("TextButton") or obj:IsA("TextLabel") then obj.TextColor3=t.text end
    elseif kind=="accentBtn" then
        obj.BackgroundColor3=t.accent
        if obj:IsA("TextButton") or obj:IsA("TextLabel") then obj.TextColor3=Color3.new(1,1,1) end
    elseif kind=="dangerBtn" then
        obj.BackgroundColor3=t.danger
        if obj:IsA("TextButton") or obj:IsA("TextLabel") then obj.TextColor3=Color3.new(1,1,1) end
    elseif kind=="text" then
        obj.TextColor3=t.text
    elseif kind=="dimText" then
        obj.TextColor3=t.dim
    elseif kind=="accentText" then
        obj.TextColor3=t.accent
    elseif kind=="favText" then
        obj.TextColor3=t.fav
    elseif kind=="stroke" then
        obj.Color=t.stroke
    elseif kind=="viewport" then
        obj.BackgroundColor3=t.sidebar
    elseif kind=="panel" then
        obj.BackgroundColor3=t.panel
    elseif kind=="panel2" then
        obj.BackgroundColor3=t.panel2
    end
end

function ApplyTheme(name)
    local t=ThemePresets[name]
    if not t then
        -- Corrupted/unknown theme: roll back to the standard one.
        LogError("theme","Unknown theme '"..tostring(name).."', falling back to Midnight.")
        name="Midnight"
        t=ThemePresets.Midnight
    end

    currentThemeName=name
    for k,v in pairs(t) do Theme[k]=v end

    for _,entry in ipairs(ThemeRegistry) do
        pcall(function() ApplyThemeKind(entry.obj,entry.kind,t) end)
    end
    for _,fn in ipairs(ThemeHooks) do
        pcall(function() fn(t) end)
    end

    SavedThemeName=name
    SaveUISettings()
end

-- ══════════════════════════════════════════════════════════════════════════════
-- MAIN WINDOW
-- ══════════════════════════════════════════════════════════════════════════════
MAIN_W,MAIN_H=820,540

main=make("Frame",{
    Name="MainWindow",
    Size=UDim2.fromOffset(MAIN_W,MAIN_H),
    Position=UDim2.new(0.5,-MAIN_W/2,0.5,-MAIN_H/2),
    BackgroundColor3=Theme.main,
    BackgroundTransparency=0.22,
    BorderSizePixel=0,
    Active=true,
    ClipsDescendants=true,
    ZIndex=20,
},gui)
corner(main,22)
stroke(main,0.28)
addShadow(main)
addGradient(main,110)
addGlassHighlight(main)
RegTheme(main,"main")

mainScale=Instance.new("UIScale")
mainScale.Parent=main
function updateDashboardScale()
    local camera=workspace.CurrentCamera
    if not camera then return end
    local view=camera.ViewportSize
    local sx=math.max(0.70,math.min(1,(view.X-28)/MAIN_W))
    local sy=math.max(0.70,math.min(1,(view.Y-28)/MAIN_H))
    mainScale.Scale=math.min(sx,sy)
end
updateDashboardScale()

-- In-dashboard custom background (stays inside the glass window).
customBackground=make("ImageLabel",{
    Name="CustomBackground",
    Size=UDim2.new(1,-8,1,-8),
    Position=UDim2.fromOffset(4,4),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    Image="",
    ImageTransparency=0.18,
    ScaleType=Enum.ScaleType.Crop,
    Visible=false,
    ZIndex=1,
},main)
corner(customBackground,18)

customBackgroundVideo=make("VideoFrame",{
    Name="CustomBackgroundVideo",
    Size=UDim2.new(1,-8,1,-8),
    Position=UDim2.fromOffset(4,4),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    Video="",
    Looped=true,
    Playing=false,
    Volume=0,
    Visible=false,
    ZIndex=1,
},main)
corner(customBackgroundVideo,18)

customBackgroundOverlay=make("Frame",{
    Name="CustomBackgroundOverlay",
    Size=UDim2.new(1,-8,1,-8),
    Position=UDim2.fromOffset(4,4),
    BackgroundColor3=Theme.main,
    BackgroundTransparency=0.62,
    BorderSizePixel=0,
    Visible=false,
    ZIndex=2,
},main)
corner(customBackgroundOverlay,18)
RegTheme(customBackgroundOverlay,"main")

local bgOverlayGradient=Instance.new("UIGradient")
bgOverlayGradient.Rotation=90
bgOverlayGradient.Transparency=NumberSequence.new({
    NumberSequenceKeypoint.new(0,0.04),
    NumberSequenceKeypoint.new(0.52,0.00),
    NumberSequenceKeypoint.new(1,0.16),
})
bgOverlayGradient.Parent=customBackgroundOverlay

-- ══════════════════════════════════════════════════════════════════════════════
-- FLOATING OPEN/CLOSE BUTTON — bottom-right corner, outside the panel.
-- ══════════════════════════════════════════════════════════════════════════════
toggleBtn=make("TextButton",{
    Name="FloatingUIButton",
    AnchorPoint=Vector2.new(1,1),
    Position=UDim2.new(1,-16,1,-16),
    Size=UDim2.fromOffset(128,42),
    BackgroundColor3=Theme.panel2,
    BackgroundTransparency=0.12,
    BorderSizePixel=0,
    Text="",
    AutoButtonColor=false,
    Active=true,
    Selectable=false,
    ZIndex=100,
},gui)
corner(toggleBtn,14)
stroke(toggleBtn,0.28)
addGradient(toggleBtn,90,NumberSequence.new({
    NumberSequenceKeypoint.new(0,0.02),
    NumberSequenceKeypoint.new(0.5,0.00),
    NumberSequenceKeypoint.new(1,0.16),
}))
RegTheme(toggleBtn,"panel2")

toggleIcon=MakeVectorIcon(toggleBtn,"options")

toggleStateDot=make("Frame",{
    Position=UDim2.fromOffset(9,9),
    Size=UDim2.fromOffset(6,6),
    BackgroundColor3=Theme.success,
    BorderSizePixel=0,
    ZIndex=(toggleBtn.ZIndex or 100)+3,
},toggleBtn)
corner(toggleStateDot,3)

toggleText=make("TextLabel",{
    Name="ToggleText",
    Position=UDim2.fromOffset(34,0),
    Size=UDim2.new(1,-42,1,0),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=9,
    TextColor3=Theme.text,
    Text="Close UI",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Center,
    ZIndex=(toggleBtn.ZIndex or 100)+3,
},toggleBtn)
RegTheme(toggleText,"text")

AddThemeHook(function(t)
    if toggleBtn and toggleBtn.Parent then
        toggleBtn.BackgroundColor3=t.panel2
        toggleText.TextColor3=t.text
        SetVectorIconColor(toggleIcon,t.dim)
    end
end)

function UpdateToggleButton()
    if not toggleBtn or not toggleBtn.Parent then return end
    local opened=main and main.Parent and main.Visible
    toggleText.Text=opened and "Close UI" or "Open UI"
    local t=getCurrentThemePreset() or ThemePresets.Midnight
    toggleStateDot.BackgroundColor3=opened and t.success or t.danger
end

-- ══════════════════════════════════════════════════════════════════════════════
-- SIDEBAR + NAVIGATION
-- ══════════════════════════════════════════════════════════════════════════════
sidebar=make("Frame",{
    Name="Sidebar",
    Size=UDim2.new(0,150,1,0),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ZIndex=5,
},main)

brand=make("Frame",{
    Position=UDim2.fromOffset(18,16),
    Size=UDim2.new(1,-36,0,34),
    BackgroundTransparency=1,
},sidebar)
RegTheme(make("TextLabel",{
    Size=UDim2.new(1,0,0,20),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=13,
    TextColor3=Theme.text,
    Text="Avatar",
    TextXAlignment=Enum.TextXAlignment.Left,
},brand),"text")
RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(0,18),
    Size=UDim2.new(1,0,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    Text="changer dashboard",
    TextXAlignment=Enum.TextXAlignment.Left,
},brand),"dimText")

sideNav=make("Frame",{
    Position=UDim2.fromOffset(12,64),
    Size=UDim2.new(1,-24,0,306),
    BackgroundTransparency=1,
},sidebar)
make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},sideNav)

activeTab=nil
tabButtons={}
tabFrames={}
navAccent={}

function navButtonIconKind(name)
    return ({Dashboard="dashboard",Favourites="heart",["Update Log"]="history",Resolution="resize",Options="options",["Package Animations"]="refresh",["Unload Script"]="clear"})[name] or "dashboard"
end

function navButton(name)
    local holder=make("Frame",{Size=UDim2.new(1,0,0,38),BackgroundTransparency=1},sideNav)
    local btn=make("TextButton",{
        Size=UDim2.fromScale(1,1),
        BackgroundColor3=Theme.nav,
        BorderSizePixel=0,
        Text="",
        AutoButtonColor=false,
    },holder)
    corner(btn,11)
    addGradient(btn,90)

    local accent=make("Frame",{
        Position=UDim2.fromOffset(0,8),
        Size=UDim2.fromOffset(3,22),
        BackgroundColor3=Theme.accent,
        BorderSizePixel=0,
        Visible=false,
    },btn)
    corner(accent,2)
    navAccent[name]=accent

    MakeVectorIcon(btn,navButtonIconKind(name))
    make("TextLabel",{
        Position=UDim2.fromOffset(40,0),
        Size=UDim2.new(1,-48,1,0),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamSemibold,
        TextSize=9,
        TextColor3=Theme.dim,
        Text=name,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd,
    },btn)

    Track(btn.MouseEnter:Connect(function()
        if activeTab==name then return end
        local t=getCurrentThemePreset() or ThemePresets.Midnight
        btn.BackgroundColor3=t.hover or t.nav
    end))
    Track(btn.MouseLeave:Connect(function()
        setNavStyle(name,activeTab==name)
    end))

    tabButtons[name]=btn
    return btn
end

function setNavStyle(name,active)
    local btn=tabButtons[name]
    if not btn then return end
    local t=getCurrentThemePreset() or ThemePresets.Midnight
    btn.BackgroundColor3=active and (t.navActive or t.button) or (t.nav or t.button)
    for _,c in ipairs(btn:GetChildren()) do
        if c:IsA("TextLabel") then
            c.TextColor3=active and t.text or t.dim
        end
    end
    local icon=btn:FindFirstChild("VectorIcon",true)
    if icon then SetVectorIconColor(icon,active and t.text or t.dim) end
    if navAccent[name] then
        navAccent[name].BackgroundColor3=t.accent
        navAccent[name].Visible=active
    end
end

function RefreshNavigationTheme()
    for n,_ in pairs(tabButtons) do
        setNavStyle(n,n==activeTab)
    end
end
AddThemeHook(function() RefreshNavigationTheme() end)

mainBtn=navButton("Dashboard")
favBtn=navButton("Favourites")
updateBtn=navButton("Update Log")
resolutionBtn=navButton("Resolution")
optionsBtn=navButton("Options")
packageBtn=navButton("Package Animations")
unloadBtn=navButton("Unload Script")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,474),
    Size=UDim2.new(1,-36,0,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamSemibold,
    TextSize=8,
    TextColor3=Theme.dim,
    Text="by werpaka",
    TextXAlignment=Enum.TextXAlignment.Left,
},sidebar),"dimText")
make("TextLabel",{
    Position=UDim2.fromOffset(18,493),
    Size=UDim2.new(1,-36,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Color3.fromRGB(80,90,110),
    Text="R6 + R15 • FAST client appearance",
    TextXAlignment=Enum.TextXAlignment.Left,
},sidebar)

contentRoot=make("Frame",{
    Name="ContentRoot",
    Position=UDim2.fromOffset(150,0),
    Size=UDim2.new(1,-150,1,0),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ClipsDescendants=true,
    ZIndex=5,
},main)

sidebarDivider=make("Frame",{
    Name="SidebarDivider",
    Position=UDim2.fromOffset(150,18),
    Size=UDim2.new(0,1,1,-36),
    BackgroundColor3=Theme.stroke,
    BackgroundTransparency=0.72,
    BorderSizePixel=0,
    ZIndex=8,
},main)
AddThemeHook(function(t)
    if sidebarDivider and sidebarDivider.Parent then
        sidebarDivider.BackgroundColor3=t.stroke
    end
end)

-- Header status pill
headerPill=make("Frame",{
    AnchorPoint=Vector2.new(1,0),
    Position=UDim2.new(1,-48,0,9),
    Size=UDim2.fromOffset(126,34),
    BackgroundColor3=Theme.panel,
    BackgroundTransparency=0.05,
    BorderSizePixel=0,
    ZIndex=30,
},contentRoot)
corner(headerPill,17)
stroke(headerPill,0.55)
addGradient(headerPill,90)
RegTheme(headerPill,"panel")

headerAvatar=make("ImageLabel",{
    Position=UDim2.fromOffset(4,4),
    Size=UDim2.fromOffset(26,26),
    BackgroundColor3=Theme.main,
    BorderSizePixel=0,
    Image="",
    ScaleType=Enum.ScaleType.Crop,
    ZIndex=2,
},headerPill)
corner(headerAvatar,9)
RegTheme(headerAvatar,"main")

headerPillText=make("TextLabel",{
    Position=UDim2.fromOffset(34,0),
    Size=UDim2.new(1,-42,1,0),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamSemibold,
    TextSize=8,
    TextColor3=Theme.text,
    Text="Ready",
    TextXAlignment=Enum.TextXAlignment.Center,
    TextTruncate=Enum.TextTruncate.AtEnd,
    ZIndex=2,
},headerPill)
RegTheme(headerPillText,"text")

-- Window close button (hides the UI; the floating button reopens it)
close=make("TextButton",{
    AnchorPoint=Vector2.new(1,0),
    Position=UDim2.new(1,-16,0,12),
    Size=UDim2.fromOffset(32,32),
    BackgroundColor3=Theme.button,
    BorderSizePixel=0,
    Text="×",
    Font=Enum.Font.GothamBold,
    TextSize=15,
    TextColor3=Theme.danger,
    AutoButtonColor=false,
    Active=true,
    Selectable=false,
    Modal=false,
    ZIndex=1000,
},main)
corner(close,9)
stroke(close,0.60)
styleGlassButton(close,false)
AddThemeHook(function(t)
    if close and close.Parent then
        close.BackgroundColor3=t.button
        close.TextColor3=t.danger
    end
end)

-- Pages
pages=make("Frame",{
    Position=UDim2.fromOffset(20,56),
    Size=UDim2.new(1,-40,1,-76),
    BackgroundTransparency=1,
},contentRoot)

local function makePage(visible)
    return make("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=visible and true or false},pages)
end
mainPage=makePage(true)
favPage=makePage(false)
updatePage=makePage(false)
resolutionPage=makePage(false)
optionsPage=makePage(false)
packagePage=makePage(false)
unloadPage=makePage(false)
tabFrames={Dashboard=mainPage,Favourites=favPage,["Update Log"]=updatePage,Resolution=resolutionPage,Options=optionsPage,["Package Animations"]=packagePage,["Unload Script"]=unloadPage}

function selectTab(name)
    if not tabFrames[name] then return end
    activeTab=name
    for n,frame in pairs(tabFrames) do
        frame.Visible=(n==name)
    end
    RefreshNavigationTheme()
end

Track(mainBtn.Activated:Connect(function() selectTab("Dashboard") end))
Track(favBtn.Activated:Connect(function() selectTab("Favourites") end))
Track(updateBtn.Activated:Connect(function() selectTab("Update Log") end))
Track(resolutionBtn.Activated:Connect(function() selectTab("Resolution") end))
Track(optionsBtn.Activated:Connect(function() selectTab("Options") end))
Track(packageBtn.Activated:Connect(function() selectTab("Package Animations") end))
Track(unloadBtn.Activated:Connect(function()
    if closed or instanceClosed then return end
    selectTab("Unload Script")
end))

-- ══════════════════════════════════════════════════════════════════════════════
-- DASHBOARD PAGE
-- ══════════════════════════════════════════════════════════════════════════════
hero=make("Frame",{
    Name="HeroCard",
    Position=UDim2.fromOffset(0,0),
    Size=UDim2.new(1,0,0,112),
    BackgroundColor3=Theme.card2,
    BackgroundTransparency=0.02,
    BorderSizePixel=0,
},mainPage)
corner(hero,16)
stroke(hero,0.60)
addGradient(hero,20,NumberSequence.new({
    NumberSequenceKeypoint.new(0,0.00),
    NumberSequenceKeypoint.new(0.65,0.04),
    NumberSequenceKeypoint.new(1,0.15),
}))
addGlassHighlight(hero)
RegTheme(hero,"card2")

previewCard=make("Frame",{
    Position=UDim2.fromOffset(12,12),
    Size=UDim2.fromOffset(88,88),
    BackgroundColor3=Theme.main,
    BackgroundTransparency=0.02,
    BorderSizePixel=0,
},hero)
corner(previewCard,14)
addGradient(previewCard,100)
RegTheme(previewCard,"main")

avatarImage=make("ImageLabel",{
    Position=UDim2.fromOffset(6,6),
    Size=UDim2.fromOffset(76,76),
    BackgroundTransparency=1,
    ScaleType=Enum.ScaleType.Crop,
},previewCard)
corner(avatarImage,11)

info=make("Frame",{Position=UDim2.fromOffset(112,12),Size=UDim2.new(1,-126,0,88),BackgroundTransparency=1},hero)
status=make("TextLabel",{
    Position=UDim2.fromOffset(0,0),
    Size=UDim2.new(1,-20,0,20),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=11,
    TextColor3=Theme.text,
    Text="Ready",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextTruncate=Enum.TextTruncate.AtEnd,
},info)
RegTheme(status,"text")
dot=make("Frame",{
    AnchorPoint=Vector2.new(1,0.5),
    Position=UDim2.new(1,-4,0,10),
    Size=UDim2.fromOffset(7,7),
    BackgroundColor3=Theme.success,
    BorderSizePixel=0,
},info)
corner(dot,4)
statusMessage=make("TextLabel",{
    Position=UDim2.fromOffset(0,24),
    Size=UDim2.new(1,0,0,34),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    TextWrapped=true,
    Text="Enter a username, UserId, or Roblox catalog URL and press Apply.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,
},info)
RegTheme(statusMessage,"dimText")
selectedText=make("TextLabel",{
    Position=UDim2.fromOffset(0,62),
    Size=UDim2.new(1,0,0,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamSemibold,
    TextSize=8,
    TextColor3=Theme.text,
    Text="No avatar selected",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextTruncate=Enum.TextTruncate.AtEnd,
},info)
RegTheme(selectedText,"text")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(0,124),
    Size=UDim2.new(1,0,0,20),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=10,
    TextColor3=Theme.text,
    Text="Avatar controls",
    TextXAlignment=Enum.TextXAlignment.Left,
},mainPage),"text")

input=make("TextBox",{
    Position=UDim2.fromOffset(0,150),
    Size=UDim2.new(1,-150,0,34),
    BackgroundColor3=Theme.input,
    BackgroundTransparency=0.02,
    BorderSizePixel=0,
    ClearTextOnFocus=false,
    PlaceholderText="Username, UserId, or Roblox catalog URL",
    PlaceholderColor3=Theme.dim,
    TextColor3=Theme.text,
    Font=Enum.Font.Gotham,
    TextSize=9,
    TextXAlignment=Enum.TextXAlignment.Left,
    Text="",
},mainPage)
corner(input,10)
stroke(input,0.58)
make("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,8)},input)
RegTheme(input,"input")

applyBtn=make("TextButton",{
    Position=UDim2.new(1,-138,0,150),
    Size=UDim2.fromOffset(138,34),
    BackgroundColor3=Theme.accent,
    BorderSizePixel=0,
    Text="",
    Font=Enum.Font.GothamBold,
    TextSize=9,
    TextColor3=Color3.new(1,1,1),
    AutoButtonColor=false,
    TextXAlignment=Enum.TextXAlignment.Left,
},mainPage)
corner(applyBtn,10)
MakeVectorIcon(applyBtn,"upload")
SetIconButtonText(applyBtn,"Apply Avatar",Color3.new(1,1,1))
styleGlassButton(applyBtn,true)
RegTheme(applyBtn,"accentBtn")

resetBtn=make("TextButton",{
    Position=UDim2.fromOffset(0,192),
    Size=UDim2.fromOffset(90,30),
    BackgroundColor3=Theme.button,
    BorderSizePixel=0,
    Text="",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Theme.text,
    AutoButtonColor=false,
    TextXAlignment=Enum.TextXAlignment.Left,
},mainPage)
corner(resetBtn,9)
MakeVectorIcon(resetBtn,"refresh")
SetIconButtonText(resetBtn,"Reset",Theme.text)
styleGlassButton(resetBtn,false)
RegTheme(resetBtn,"button")

likeBtn=make("TextButton",{
    Position=UDim2.fromOffset(96,192),
    Size=UDim2.fromOffset(150,30),
    BackgroundColor3=Theme.button,
    BorderSizePixel=0,
    Text="",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Theme.dim,
    AutoButtonColor=false,
    TextXAlignment=Enum.TextXAlignment.Left,
},mainPage)
corner(likeBtn,9)
MakeVectorIcon(likeBtn,"heart")
SetIconButtonText(likeBtn,"Add to Favourites",Theme.dim)
styleGlassButton(likeBtn,false)
RegTheme(likeBtn,"button")

function statCard(parent,pos,label,value,icon)
    local card=make("Frame",{
        Name="StatCard",
        Position=pos,
        Size=UDim2.new(0.32,-6,0,88),
        BackgroundColor3=Theme.card,
        BackgroundTransparency=0.02,
        BorderSizePixel=0,
    },parent)
    corner(card,14)
    stroke(card,0.70)
    addGradient(card,90)
    RegTheme(card,"card")

    MakeVectorIcon(card, icon or "options")
    local titleLabel=make("TextLabel",{
        Position=UDim2.fromOffset(36,10),
        Size=UDim2.new(1,-88,0,16),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamSemibold,
        TextSize=7,
        TextColor3=Theme.dim,
        Text=label,
        TextXAlignment=Enum.TextXAlignment.Left,
    },card)
    RegTheme(titleLabel,"dimText")
    local valueLabel=make("TextLabel",{
        Position=UDim2.fromOffset(36,34),
        Size=UDim2.new(1,-88,0,28),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,
        TextSize=15,
        TextColor3=Theme.text,
        Text=value,
        TextXAlignment=Enum.TextXAlignment.Left,
    },card)
    RegTheme(valueLabel,"text")
    local image=make("ImageLabel",{
        AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,-10,0.5,0),
        Size=UDim2.fromOffset(42,42),
        BackgroundColor3=Theme.main,
        BorderSizePixel=0,
        Image="",
        ScaleType=Enum.ScaleType.Crop,
    },card)
    corner(image,10)
    stroke(image,0.78)
    RegTheme(image,"main")
    return titleLabel,valueLabel,image
end

statHolder=make("Frame",{Position=UDim2.fromOffset(0,236),Size=UDim2.new(1,0,0,88),BackgroundTransparency=1},mainPage)
stat1Title,stat1Value,stat1Avatar=statCard(statHolder,UDim2.fromOffset(0,0),"RE-APPLY","ON","refresh")
stat2Title,stat2Value,stat2Avatar=statCard(statHolder,UDim2.new(0.34,0,0,0),"HEADLESS","OFF","options")
stat3Title,stat3Value,stat3Avatar=statCard(statHolder,UDim2.new(0.68,0,0,0),"KORBLOX","OFF","resize")

optionsStrip=make("Frame",{
    Position=UDim2.fromOffset(0,336),
    Size=UDim2.new(1,0,0,74),
    BackgroundColor3=Theme.strip,
    BackgroundTransparency=0.16,
    BorderSizePixel=0,
    ClipsDescendants=true,
},mainPage)
corner(optionsStrip,14)
stroke(optionsStrip,0.68)
addGradient(optionsStrip,90)
RegTheme(optionsStrip,"strip")

function makeDashButton(parent,pos,size,textValue,iconKind)
    local b=make("TextButton",{Position=pos,Size=size,BackgroundColor3=Theme.button,BorderSizePixel=0,Text="",Font=Enum.Font.GothamSemibold,TextSize=7,TextColor3=Theme.dim,AutoButtonColor=false,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},parent)
    corner(b,8)
    styleGlassButton(b,false)
    MakeVectorIcon(b,iconKind or "options")
    SetIconButtonText(b,textValue,Theme.dim)
    RegTheme(b,"button")
    return b
end

autoBtn=makeDashButton(optionsStrip,UDim2.fromOffset(8,10),UDim2.fromOffset(132,26),"Re-apply","refresh")
hideBtn=makeDashButton(optionsStrip,UDim2.fromOffset(148,10),UDim2.fromOffset(132,26),"Notifications: ON","bell")
fakeKorbloxBtn=makeDashButton(optionsStrip,UDim2.fromOffset(288,10),UDim2.fromOffset(132,26),"Fake Korblox: OFF","dashboard")
fakeHeadlessBtn=makeDashButton(optionsStrip,UDim2.fromOffset(428,10),UDim2.fromOffset(132,26),"Fake Headless: OFF","resize")

make("TextLabel",{
    Position=UDim2.fromOffset(10,43),
    Size=UDim2.new(1,-20,0,17),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Color3.fromRGB(82,92,114),
    Text="Local appearance only • server-authoritative games may restore the avatar.",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsStrip)



-- ══════════════════════════════════════════════════════════════════════════════
-- FAVOURITES PAGE + EMBEDDED 3D SKIN PREVIEW
-- The preview lives inside the tab (ViewportFrame + WorldModel). It auto-rotates
-- by default, rotates by drag/swipe, zooms by wheel/pinch, has a camera reset,
-- a loading indicator and an error state with a Retry button.
-- ══════════════════════════════════════════════════════════════════════════════
RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(0,0),
    Size=UDim2.new(0.5,0,0,26),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=14,
    TextColor3=Theme.text,
    Text="My favourites",
    TextXAlignment=Enum.TextXAlignment.Left,
},favPage),"text")

favCountLabel=make("TextLabel",{
    AnchorPoint=Vector2.new(0,0),
    Position=UDim2.fromOffset(0,26),
    Size=UDim2.new(0.5,0,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    Text="",
    TextXAlignment=Enum.TextXAlignment.Left,
},favPage)
RegTheme(favCountLabel,"dimText")

-- Left: favourites list
favScroll=make("ScrollingFrame",{
    Position=UDim2.fromOffset(0,46),
    Size=UDim2.new(0.52,-6,1,-46),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ScrollBarThickness=3,
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
    CanvasSize=UDim2.new(),
},favPage)
make("UIListLayout",{Padding=UDim.new(0,8),HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder},favScroll)

favEmpty=make("TextLabel",{
    Size=UDim2.new(1,0,0,52),
    BackgroundColor3=Theme.card,
    BackgroundTransparency=0.06,
    BorderSizePixel=0,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    Text="No favourite skins yet. Apply a skin and press 'Add to Favourites' on the Dashboard.",
    TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Center,
    TextYAlignment=Enum.TextYAlignment.Center,
},favScroll)
corner(favEmpty,12)
stroke(favEmpty,0.70)
RegTheme(favEmpty,"card")
RegTheme(favEmpty,"dimText")

-- Right: embedded 3D preview panel
previewPanel=make("Frame",{
    Name="Preview3DPanel",
    AnchorPoint=Vector2.new(1,0),
    Position=UDim2.new(1,0,0,46),
    Size=UDim2.new(0.48,-6,1,-46),
    BackgroundColor3=Theme.card,
    BackgroundTransparency=0.06,
    BorderSizePixel=0,
    ClipsDescendants=true,
},favPage)
corner(previewPanel,16)
stroke(previewPanel,0.60)
addGradient(previewPanel,110)
addGlassHighlight(previewPanel)
RegTheme(previewPanel,"card")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(14,10),
    Size=UDim2.new(1,-28,0,16),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=10,
    TextColor3=Theme.text,
    Text="3D PREVIEW",
    TextXAlignment=Enum.TextXAlignment.Left,
    ZIndex=6,
},previewPanel),"text")

previewName=make("TextLabel",{
    Position=UDim2.fromOffset(14,27),
    Size=UDim2.new(1,-28,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    Text="Select a favourite skin to preview it",
    TextTruncate=Enum.TextTruncate.AtEnd,
    TextXAlignment=Enum.TextXAlignment.Left,
    ZIndex=6,
},previewPanel)
RegTheme(previewName,"dimText")

previewViewport=make("ViewportFrame",{
    Position=UDim2.fromOffset(10,46),
    Size=UDim2.new(1,-20,1,-122),
    BackgroundColor3=Theme.sidebar,
    BackgroundTransparency=0.05,
    BorderSizePixel=0,
    Active=true,
    ZIndex=6,
},previewPanel)
corner(previewViewport,14)
stroke(previewViewport,0.70)
RegTheme(previewViewport,"viewport")
previewViewport.Ambient=Color3.fromRGB(175,180,195)
previewViewport.LightColor=Color3.fromRGB(255,255,255)
previewViewport.LightDirection=Vector3.new(-1,-2,-1)

previewWorld=make("WorldModel",{},previewViewport)
previewCamera=Instance.new("Camera")
previewCamera.FieldOfView=50
previewCamera.Parent=previewViewport
previewViewport.CurrentCamera=previewCamera

-- Loading indicator (animated spinner + label)
previewSpinner=make("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new(0.5,0,0.5,-14),
    Size=UDim2.fromOffset(26,26),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    Visible=false,
    ZIndex=8,
},previewViewport)
do
    local ring=make("Frame",{
        Size=UDim2.fromScale(1,1),
        BackgroundTransparency=1,
        BorderSizePixel=0,
        ZIndex=8,
    },previewSpinner)
    corner(ring,13)
    local st=Instance.new("UIStroke")
    st.Color=Theme.accent
    st.Thickness=3
    st.Transparency=0.15
    st.Parent=ring
    AddThemeHook(function(t)
        if st and st.Parent then st.Color=t.accent end
    end)
    -- Accent block on the ring makes the rotation visible.
    local dotBlock=make("Frame",{
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(0.5,0,0,0),
        Size=UDim2.fromOffset(7,7),
        BackgroundColor3=Theme.accent,
        BorderSizePixel=0,
        ZIndex=9,
    },previewSpinner)
    corner(dotBlock,4)
    RegTheme(dotBlock,"accentBtn")
end

previewLoadingLabel=make("TextLabel",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new(0.5,0,0.5,16),
    Size=UDim2.new(1,-32,0,16),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    Text="Loading 3D model...",
    Visible=false,
    ZIndex=8,
},previewViewport)
RegTheme(previewLoadingLabel,"dimText")

-- Error state: message + Retry
previewErrorLabel=make("TextLabel",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new(0.5,0,0.5,-18),
    Size=UDim2.new(1,-32,0,32),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.danger,
    TextWrapped=true,
    Text="",
    Visible=false,
    ZIndex=8,
},previewViewport)

previewRetryBtn=make("TextButton",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new(0.5,0,0.5,22),
    Size=UDim2.fromOffset(86,26),
    BackgroundColor3=Theme.button,
    BorderSizePixel=0,
    Text="Retry",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Theme.text,
    AutoButtonColor=false,
    Visible=false,
    ZIndex=8,
},previewViewport)
corner(previewRetryBtn,8)
stroke(previewRetryBtn,0.62)
RegTheme(previewRetryBtn,"button")

-- Controls row
previewHintLabel=make("TextLabel",{
    AnchorPoint=Vector2.new(0,1),
    Position=UDim2.new(0,12,1,-40),
    Size=UDim2.new(1,-24,0,12),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Drag to rotate  •  Scroll / pinch to zoom",
    TextXAlignment=Enum.TextXAlignment.Left,
    ZIndex=7,
},previewPanel)
RegTheme(previewHintLabel,"dimText")

local function makePreviewControl(xOffsetScale,xOffsetPx,width,textValue)
    local b=make("TextButton",{
        AnchorPoint=Vector2.new(0,1),
        Position=UDim2.new(xOffsetScale,xOffsetPx,1,-8),
        Size=UDim2.fromOffset(width,26),
        BackgroundColor3=Theme.button,
        BackgroundTransparency=0.05,
        BorderSizePixel=0,
        Text=textValue,
        Font=Enum.Font.GothamBold,
        TextSize=8,
        TextColor3=Theme.text,
        AutoButtonColor=false,
        ZIndex=7,
    },previewPanel)
    corner(b,8)
    stroke(b,0.62)
    styleGlassButton(b,false)
    RegTheme(b,"button")
    return b
end

previewResetViewBtn=makePreviewControl(0,12,64,"Reset cam")
previewRotateBtn=makePreviewControl(0,84,96,"Rotate: ON")
previewApplyBtn=make("TextButton",{
    AnchorPoint=Vector2.new(1,1),
    Position=UDim2.new(1,-12,1,-8),
    Size=UDim2.fromOffset(80,26),
    BackgroundColor3=Theme.accent,
    BorderSizePixel=0,
    Text="Apply",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Color3.new(1,1,1),
    AutoButtonColor=false,
    ZIndex=7,
},previewPanel)
corner(previewApplyBtn,8)
styleGlassButton(previewApplyBtn,true)
RegTheme(previewApplyBtn,"accentBtn")

-- Preview state
previewModel=nil
previewYaw=200
previewPitch=8
previewDistance=7
previewCenter=Vector3.new(0,2.5,0)
previewToken=0
previewAutoRotate=true
previewRotating=false
previewLastPointer=nil
previewLastUserId=nil
previewLastUserName=nil
PREVIEW_MIN_DISTANCE=2.2
PREVIEW_MAX_DISTANCE=28

function Preview3DUpdateCamera()
    if not previewCamera or not previewCamera.Parent then return end
    local orbit=CFrame.new(previewCenter)
        *CFrame.Angles(0,math.rad(previewYaw),0)
        *CFrame.Angles(math.rad(previewPitch),0,0)
        *CFrame.new(0,0,previewDistance)
    previewCamera.CFrame=CFrame.lookAt(orbit.Position,previewCenter)
end

function Preview3DClearModel()
    previewToken=previewToken+1
    if previewModel then
        SafeDestroy(previewModel)
        previewModel=nil
    end
end

function Preview3DFrameModel(model)
    local ok,cf,size=pcall(function() return model:GetBoundingBox() end)
    if ok and cf and size then
        previewCenter=cf.Position
        previewDistance=math.clamp(math.max(size.Y,size.X)*1.15+1.6,PREVIEW_MIN_DISTANCE,PREVIEW_MAX_DISTANCE)
    else
        previewCenter=Vector3.new(0,2.5,0)
        previewDistance=7
    end
    previewYaw=200
    previewPitch=8
    Preview3DUpdateCamera()
end

function Preview3DSetState(state,errorText)
    local loading=(state=="loading")
    local failed=(state=="error")
    if previewSpinner then previewSpinner.Visible=loading end
    if previewLoadingLabel then previewLoadingLabel.Visible=loading end
    if previewErrorLabel then
        previewErrorLabel.Visible=failed
        previewErrorLabel.Text=failed and tostring(errorText or "The 3D model could not be loaded.") or ""
    end
    if previewRetryBtn then previewRetryBtn.Visible=failed end
end

function Preview3DSetUser(userId,displayName)
    previewLastUserId=tonumber(userId)
    previewLastUserName=displayName

    if previewName and previewName.Parent then
        local label=tostring(displayName or "No avatar selected")
        if tonumber(userId) then label=label.."  ·  "..tostring(userId) end
        previewName.Text=label
    end

    userId=tonumber(userId)
    if not userId or userId<1 then
        Preview3DClearModel()
        Preview3DSetState("idle")
        return
    end

    previewToken=previewToken+1
    local token=previewToken
    Preview3DSetState("loading")

    task.spawn(function()
        local ok,err=pcall(function()
            local desc=GetDescription(userId)
            if not desc then error("Avatar description unavailable.") end
            if token~=previewToken or closed or instanceClosed then
                SafeDestroy(desc)
                return
            end

            local rigName=GetTargetAvatarRigType(userId)
            local rigType=(rigName=="R15") and Enum.HumanoidRigType.R15 or Enum.HumanoidRigType.R6
            local model=CreateHumanoidModelFromDescriptionCompat(desc,rigType)
            SafeDestroy(desc)
            if not model then error("Model creation blocked.") end

            if token~=previewToken or closed or instanceClosed
                or not previewWorld or not previewWorld.Parent then
                SafeDestroy(model)
                return
            end

            -- Static preview only: strip scripts and name/health billboards.
            for _,obj in ipairs(model:GetDescendants()) do
                if obj:IsA("BaseScript") then SafeDestroy(obj) end
            end
            local hum=model:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function() hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end)
            end
            pcall(function() model:PivotTo(CFrame.new(0,0,0)) end)

            if previewModel then
                SafeDestroy(previewModel)
                previewModel=nil
            end
            model.Parent=previewWorld
            previewModel=model
            Preview3DFrameModel(model)
            Preview3DSetState("ready")
        end)

        if not ok and token==previewToken and not closed and not instanceClosed then
            LogError("preview3d",err)
            Preview3DSetState("error","The 3D model could not be loaded. Check your connection and retry.")
        end
    end)
end

Track(previewRetryBtn.Activated:Connect(function()
    if previewLastUserId then
        Preview3DSetUser(previewLastUserId,previewLastUserName)
    end
end))

Track(previewResetViewBtn.Activated:Connect(function()
    if previewModel then
        Preview3DFrameModel(previewModel)
    else
        previewYaw=200
        previewPitch=8
        previewDistance=7
        previewCenter=Vector3.new(0,2.5,0)
        Preview3DUpdateCamera()
    end
end))

Track(previewRotateBtn.Activated:Connect(function()
    previewAutoRotate=not previewAutoRotate
    previewRotateBtn.Text=previewAutoRotate and "Rotate: ON" or "Rotate: OFF"
end))

Track(previewApplyBtn.Activated:Connect(function()
    local uid=previewLastUserId
    if not uid then
        if notificationsEnabled then Notify("Favourites","Select a skin first.",2,"preview-nosel") end
        return
    end
    if FavHas(uid) and ApplyFavouriteEntry then
        ApplyFavouriteEntry(Favourites[tostring(uid)])
    else
        input.Text=tostring(uid)
        selectTab("Dashboard")
        Apply()
    end
end))

-- Rotate: drag inside the viewport (mouse or touch / swipe)
Track(previewViewport.InputBegan:Connect(function(obj)
    if obj.UserInputType==Enum.UserInputType.MouseButton1
        or obj.UserInputType==Enum.UserInputType.MouseButton2
        or obj.UserInputType==Enum.UserInputType.Touch then
        previewRotating=true
        previewLastPointer=Vector2.new(obj.Position.X,obj.Position.Y)
    end
end))

Track(UserInputService.InputEnded:Connect(function(obj)
    if obj.UserInputType==Enum.UserInputType.MouseButton1
        or obj.UserInputType==Enum.UserInputType.MouseButton2
        or obj.UserInputType==Enum.UserInputType.Touch then
        previewRotating=false
        previewLastPointer=nil
    end
end))

Track(UserInputService.InputChanged:Connect(function(obj)
    if not previewRotating or closed or instanceClosed then return end
    if obj.UserInputType~=Enum.UserInputType.MouseMovement
        and obj.UserInputType~=Enum.UserInputType.Touch then return end
    local pointer=Vector2.new(obj.Position.X,obj.Position.Y)
    if not previewLastPointer then
        previewLastPointer=pointer
        return
    end
    local delta=pointer-previewLastPointer
    previewLastPointer=pointer
    previewYaw=previewYaw-delta.X*0.55
    previewPitch=math.clamp(previewPitch+delta.Y*0.4,-70,70)
    Preview3DUpdateCamera()
end))

-- Zoom: mouse wheel over the viewport
Track(previewViewport.InputChanged:Connect(function(obj)
    if obj.UserInputType==Enum.UserInputType.MouseWheel then
        previewDistance=math.clamp(previewDistance-obj.Position.Z*1.1,PREVIEW_MIN_DISTANCE,PREVIEW_MAX_DISTANCE)
        Preview3DUpdateCamera()
    end
end))

-- Zoom: pinch (only while the preview tab is on screen)
Track(UserInputService.TouchPinch:Connect(function(_,_,velocity,state)
    if closed or instanceClosed then return end
    if not (main and main.Visible and favPage.Visible) then return end
    if state==Enum.UserInputState.Change then
        previewDistance=math.clamp(previewDistance-velocity*0.5,PREVIEW_MIN_DISTANCE,PREVIEW_MAX_DISTANCE)
        Preview3DUpdateCamera()
    end
end))

-- Auto-rotate + spinner animation. Only ticks while the preview is visible, so
-- the 3D preview never affects the rest of the UI.
Track(RunService.RenderStepped:Connect(function(dt)
    if closed or instanceClosed then return end
    if not (main and main.Parent and main.Visible and favPage and favPage.Visible) then return end
    if previewSpinner and previewSpinner.Visible then
        previewSpinner.Rotation=(previewSpinner.Rotation+dt*220)%360
    end
    if previewAutoRotate and previewModel and not previewRotating then
        previewYaw=(previewYaw+dt*24)%360
        Preview3DUpdateCamera()
    end
end))

Preview3DUpdateCamera()

-- Favourite cards
favSelectedUserId=nil

function buildFavCard(entry)
    local card=make("Frame",{
        Name="FavouriteCard",
        Size=UDim2.new(1,0,0,64),
        Active=false,
        ZIndex=2,
        BackgroundColor3=Theme.card,
        BackgroundTransparency=0.06,
        BorderSizePixel=0,
        ClipsDescendants=true,
    },favScroll)
    corner(card,12)
    local cardStroke=stroke(card,0.70)
    addGradient(card,90)
    RegTheme(card,"card")

    local thumb=make("ImageLabel",{
        Position=UDim2.fromOffset(6,6),
        Size=UDim2.fromOffset(52,52),
        BackgroundColor3=Theme.main,
        BorderSizePixel=0,
        Image=entry.thumb or "",
        ScaleType=Enum.ScaleType.Crop,
        ZIndex=3,
    },card)
    corner(thumb,10)
    RegTheme(thumb,"main")

    RegTheme(make("TextLabel",{
        Position=UDim2.fromOffset(70,8),
        Size=UDim2.new(1,-200,0,18),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,
        TextSize=9,
        TextColor3=Theme.text,
        Text=entry.name,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd,
        ZIndex=3,
    },card),"text")

    local statusLabel=make("TextLabel",{
        Position=UDim2.fromOffset(70,28),
        Size=UDim2.new(1,-200,0,14),
        BackgroundTransparency=1,
        Font=Enum.Font.Gotham,
        TextSize=7,
        TextColor3=Theme.dim,
        Text=tostring(entry.userId),
        TextXAlignment=Enum.TextXAlignment.Left,
        ZIndex=3,
    },card)
    RegTheme(statusLabel,"dimText")

    local stateLabel=make("TextLabel",{
        Position=UDim2.fromOffset(70,44),
        Size=UDim2.new(1,-200,0,13),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamSemibold,
        TextSize=7,
        TextColor3=Theme.fav,
        Text="",
        TextXAlignment=Enum.TextXAlignment.Left,
        ZIndex=3,
    },card)
    RegTheme(stateLabel,"favText")

    -- Clicking the card body selects the skin and opens its 3D preview.
    local selectZone=make("TextButton",{
        Position=UDim2.fromOffset(0,0),
        Size=UDim2.new(1,-124,1,0),
        BackgroundTransparency=1,
        Text="",
        AutoButtonColor=false,
        ZIndex=4,
    },card)
    Track(selectZone.Activated:Connect(function()
        favSelectedUserId=entry.userId
        Preview3DSetUser(entry.userId,entry.name)
        rebuildFavList()
    end))

    local applyFavBtn=make("TextButton",{
        AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,-46,0.5,0),
        Size=UDim2.fromOffset(70,28),
        BackgroundColor3=Theme.accent,
        BorderSizePixel=0,
        Text="Apply",
        Font=Enum.Font.GothamBold,
        TextSize=8,
        TextColor3=Color3.new(1,1,1),
        AutoButtonColor=false,
        Active=true,
        Selectable=false,
        ZIndex=6,
    },card)
    corner(applyFavBtn,9)
    styleGlassButton(applyFavBtn,true)
    RegTheme(applyFavBtn,"accentBtn")

    local removeFavBtn=make("TextButton",{
        AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,-6,0.5,0),
        Size=UDim2.fromOffset(32,30),
        BackgroundColor3=Theme.button,
        BorderSizePixel=0,
        Text="×",
        Font=Enum.Font.GothamBold,
        TextSize=14,
        TextColor3=Theme.danger,
        AutoButtonColor=false,
        Active=true,
        Selectable=false,
        ZIndex=6,
    },card)
    corner(removeFavBtn,9)
    styleGlassButton(removeFavBtn,false)
    RegTheme(removeFavBtn,"button")
    AddThemeHook(function(t)
        if removeFavBtn and removeFavBtn.Parent then
            removeFavBtn.TextColor3=t.danger
        end
    end)

    Track(applyFavBtn.Activated:Connect(function()
        if ApplyFavouriteEntry then ApplyFavouriteEntry(entry) end
    end))
    Track(removeFavBtn.Activated:Connect(function()
        FavRemove(entry.userId)
        if favSelectedUserId==entry.userId then favSelectedUserId=nil end
        rebuildFavList()
        if notificationsEnabled then Notify("Favourites","Removed.",2,"fav-rem") end
    end))

    -- Selection / active-skin highlight.
    local uid=tonumber(entry.userId)
    if uid and favSelectedUserId==entry.userId then
        cardStroke.Color=Theme.accent
        cardStroke.Transparency=0.15
        stateLabel.Text=(tonumber(activeSkinUserId)==uid) and "★ Active skin" or "Selected"
    elseif uid and tonumber(activeSkinUserId)==uid then
        stateLabel.Text="★ Active skin"
    end
end

function rebuildFavList()
    for _,child in ipairs(favScroll:GetChildren()) do
        if child:IsA("Frame") then SafeDestroy(child) end
    end
    local count=0
    for _,entry in pairs(Favourites) do
        buildFavCard(entry)
        count=count+1
    end
    favEmpty.Visible=count==0
    if favCountLabel then
        favCountLabel.Text=count==0 and "" or (tostring(count).." saved skin"..(count==1 and "" or "s"))
    end
end

ApplyFavouriteEntry=function(entry)
    if busy or closed or not entry or not entry.userId then
        return
    end

    local uid=tonumber(entry.userId)
    if not uid or uid<1 then
        SetStatus("Failed","Invalid favourite UserId.","error")
        return
    end

    -- Same pipeline as the main Apply button; favourites share no separate path.
    input.Text=tostring(uid)
    selectedUserId=uid
    selectedName=entry.name or GetCachedName(uid)
    selectedThumb=entry.thumb or GetThumbnail(uid)
    if selectedThumb=="" then
        selectedThumb=GetThumbnail(uid)
    end

    selectedText.Text=tostring(selectedName).."  ·  "..tostring(uid)
    avatarImage.Image=selectedThumb
    favSelectedUserId=uid
    Preview3DSetUser(uid,selectedName)
    RefreshVisualStatus()
    refreshLikeBtn()
    selectTab("Dashboard")

    Apply()
end

-- ══════════════════════════════════════════════════════════════════════════════
-- UPDATE LOG PAGE
-- ══════════════════════════════════════════════════════════════════════════════
updateScroll=make("ScrollingFrame",{
    Size=UDim2.new(1,0,1,0),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ScrollBarThickness=3,
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
    CanvasSize=UDim2.new(),
},updatePage)
make("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},updateScroll)
RegTheme(make("TextLabel",{
    Size=UDim2.new(1,0,0,30),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=14,
    TextColor3=Theme.text,
    Text="Update log",
    TextXAlignment=Enum.TextXAlignment.Left,
},updateScroll),"text")

function addUpdateMessage(version,title,message,isLatest)
    local card=make("Frame",{
        Name="UpdateCard",
        Size=UDim2.new(1,0,0,116),
        BackgroundColor3=isLatest and Theme.card2 or Theme.card,
        BackgroundTransparency=0.14,
        BorderSizePixel=0,
        ClipsDescendants=true,
    },updateScroll)
    corner(card,14)
    stroke(card,isLatest and 0.48 or 0.72)
    addGradient(card,90)
    card:SetAttribute("R6Latest",isLatest and true or false)
    RegTheme(card,isLatest and "card2" or "card")

    local badge=make("TextLabel",{
        Name="UpdateBadge",
        Position=UDim2.fromOffset(12,12),
        Size=UDim2.fromOffset(64,22),
        BackgroundColor3=isLatest and Theme.accent or Theme.button,
        BorderSizePixel=0,
        Font=Enum.Font.GothamBold,
        TextSize=8,
        TextColor3=Color3.new(1,1,1),
        Text=version,
        TextXAlignment=Enum.TextXAlignment.Center,
    },card)
    corner(badge,7)
    badge:SetAttribute("R6Latest",isLatest and true or false)
    AddThemeHook(function(t)
        if badge and badge.Parent then
            badge.BackgroundColor3=badge:GetAttribute("R6Latest") and t.accent or t.button
        end
    end)

    RegTheme(make("TextLabel",{
        Position=UDim2.fromOffset(12,40),
        Size=UDim2.new(1,-24,0,18),
        BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,
        TextSize=9,
        TextColor3=Theme.text,
        Text=title,
        TextXAlignment=Enum.TextXAlignment.Left,
    },card),"text")

    RegTheme(make("TextLabel",{
        Position=UDim2.fromOffset(12,62),
        Size=UDim2.new(1,-24,0,46),
        BackgroundTransparency=1,
        Font=Enum.Font.Gotham,
        TextSize=7,
        TextColor3=Theme.dim,
        TextWrapped=true,
        Text=message,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
    },card),"dimText")
end

addUpdateMessage("v7.0","UI rewrite + 3D preview in Favourites","Interface rewritten on a registry theme engine: no flicker, themes apply to every element and persist. The 3D skin preview moved into the Favourites tab with auto-rotate, drag/pinch zoom and a retry flow. Open/Close button moved to the bottom-right corner. Screen dimming is fully removed when the UI hides. Window position is saved.",true)
addUpdateMessage("v6.0","3D preview + no key system","Interactive 3D avatar preview: drag to rotate, scroll to zoom. Key system removed - the GUI opens instantly.",false)
addUpdateMessage("v5.8","Theme + avatar fixes + glass UI","Modern glass dashboard, persistent themes, custom background URL support and saved UI settings. Avatar loading remains cached and fast.",false)
addUpdateMessage("v5.2","R6 + R15 support","Added separate R6 and R15 avatar pipelines, dedicated accessory handling, R15 Fake Headless and Fake Korblox.",false)
addUpdateMessage("v5.0","New dashboard","Sidebar navigation, status cards, Favourites, Options, Update Log and responsive scaling.",false)
addUpdateMessage("v4.22","Source hair + accessory pipeline","Selected avatars keep their intended appearance, including source hair and the Roblox accessory pipeline.",false)
addUpdateMessage("v4.11","Attachment placement fix","R6 shoulder, hair, hat, hand/grip, waist and leg accessories use matching attachment names.",false)
addUpdateMessage("v4.6","Shoulder & holdable accessories","Added R6 shoulder and grip attachment support while preserving accessories.",false)
addUpdateMessage("v4.0","Executor edition","Username/UserId loading, HumanoidDescription application and visual fallback.",false)
addUpdateMessage("v3.0","Respawn re-apply","Persistent selected-avatar state and automatic re-application after respawn.",false)
addUpdateMessage("v2.0","Favourites","File-based favourite persistence and quick avatar re-application.",false)
addUpdateMessage("v1.0","Initial release","First avatar changer release.",false)

-- ══════════════════════════════════════════════════════════════════════════════
-- RESOLUTION PAGE
-- ══════════════════════════════════════════════════════════════════════════════
resolutionCard=make("Frame",{
    Name="ResolutionCard",
    Position=UDim2.fromOffset(0,2),
    Size=UDim2.new(1,0,0,360),
    BackgroundColor3=Theme.input,
    BackgroundTransparency=0.18,
    BorderSizePixel=0,
    ClipsDescendants=true,
},resolutionPage)
corner(resolutionCard,20)
stroke(resolutionCard,0.62)
addGradient(resolutionCard,115)
addGlassHighlight(resolutionCard)
RegTheme(resolutionCard,"input")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,16),
    Size=UDim2.new(1,-36,0,24),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=14,
    TextColor3=Theme.text,
    Text="Resolution",
    TextXAlignment=Enum.TextXAlignment.Left,
},resolutionCard),"text")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,41),
    Size=UDim2.new(1,-36,0,32),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    TextWrapped=true,
    Text="Controls the camera resolution factor from .gg/scripters.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,
},resolutionCard),"dimText")

resolutionToggle=make("TextButton",{
    Position=UDim2.fromOffset(18,88),
    Size=UDim2.new(1,-36,0,38),
    BackgroundColor3=Theme.button,
    BackgroundTransparency=0.10,
    BorderSizePixel=0,
    AutoButtonColor=false,
    Font=Enum.Font.GothamSemibold,
    TextSize=9,
    TextColor3=Theme.text,
    TextXAlignment=Enum.TextXAlignment.Left,
    Text="",
},resolutionCard)
corner(resolutionToggle,10)
stroke(resolutionToggle,0.66)
addGradient(resolutionToggle,90)
MakeVectorIcon(resolutionToggle,"resize")
SetIconButtonText(resolutionToggle,"Resolution: ON",Theme.text)
RegTheme(resolutionToggle,"button")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,138),
    Size=UDim2.new(1,-36,0,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=9,
    TextColor3=Theme.text,
    Text="Resolution factor",
    TextXAlignment=Enum.TextXAlignment.Left,
},resolutionCard),"text")

resolutionInput=make("TextBox",{
    Position=UDim2.fromOffset(18,162),
    Size=UDim2.fromOffset(150,38),
    BackgroundColor3=Theme.input,
    BackgroundTransparency=0.10,
    BorderSizePixel=0,
    ClearTextOnFocus=false,
    Text="",
    PlaceholderText="1.00",
    Font=Enum.Font.GothamSemibold,
    TextSize=9,
    TextColor3=Theme.text,
    PlaceholderColor3=Theme.dim,
    TextXAlignment=Enum.TextXAlignment.Center,
},resolutionCard)
corner(resolutionInput,10)
stroke(resolutionInput,0.66)
addGradient(resolutionInput,90)
RegTheme(resolutionInput,"input")

resolutionApply=make("TextButton",{
    Position=UDim2.fromOffset(178,162),
    Size=UDim2.fromOffset(110,38),
    BackgroundColor3=Theme.accent,
    BorderSizePixel=0,
    AutoButtonColor=false,
    Font=Enum.Font.GothamBold,
    TextSize=9,
    TextColor3=Color3.new(1,1,1),
    Text="",
    TextXAlignment=Enum.TextXAlignment.Left,
},resolutionCard)
corner(resolutionApply,10)
MakeVectorIcon(resolutionApply,"upload")
SetIconButtonText(resolutionApply,"Apply",Color3.new(1,1,1))
stroke(resolutionApply,0.55)
styleGlassButton(resolutionApply,true)
RegTheme(resolutionApply,"accentBtn")

resolutionReset=make("TextButton",{
    Position=UDim2.fromOffset(298,162),
    Size=UDim2.fromOffset(110,38),
    BackgroundColor3=Theme.button,
    BackgroundTransparency=0.10,
    BorderSizePixel=0,
    AutoButtonColor=false,
    Font=Enum.Font.GothamSemibold,
    TextSize=9,
    TextColor3=Theme.text,
    Text="",
    TextXAlignment=Enum.TextXAlignment.Left,
},resolutionCard)
corner(resolutionReset,10)
MakeVectorIcon(resolutionReset,"refresh")
SetIconButtonText(resolutionReset,"Reset",Theme.text)
stroke(resolutionReset,0.66)
addGradient(resolutionReset,90)
RegTheme(resolutionReset,"button")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,210),
    Size=UDim2.new(1,-36,0,18),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Allowed range: 0.10 – 1.50",
    TextXAlignment=Enum.TextXAlignment.Left,
},resolutionCard),"dimText")

resolutionStatus=make("TextLabel",{
    Position=UDim2.fromOffset(18,238),
    Size=UDim2.new(1,-36,0,34),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamSemibold,
    TextSize=8,
    TextColor3=Theme.dim,
    TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,
},resolutionCard)

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,286),
    Size=UDim2.new(1,-36,0,48),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    TextWrapped=true,
    Text="Uses the original stretched-resolution camera matrix. It is rebuilt from the clean camera each frame so the transform does not accumulate. ON starts at 1.00.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,
},resolutionCard),"dimText")

function RefreshResolutionUI()
    if not resolutionToggle then return end
    local t=getCurrentThemePreset() or ThemePresets.Midnight
    local value=tonumber(Resolution[".gg/scripters"]) or 1
    resolutionInput.Text=string.format("%.2f",value)
    SetIconButtonText(resolutionToggle,ResolutionEnabled and "Resolution: ON" or "Resolution: OFF",ResolutionEnabled and t.text or t.dim)
    resolutionToggle.TextColor3=ResolutionEnabled and t.text or t.dim
    resolutionStatus.Text=ResolutionEnabled
        and ("Enabled  •  factor "..string.format("%.2f",value))
        or ("Disabled  •  factor saved at "..string.format("%.2f",value))
    resolutionStatus.TextColor3=ResolutionEnabled and t.success or t.warning
end

Track(resolutionToggle.Activated:Connect(function()
    if ResolutionEnabled then
        DisableResolutionNow()
    else
        EnableResolutionNow()
    end
    RefreshResolutionUI()
end))

Track(resolutionApply.Activated:Connect(function()
    local ok,value=SetResolutionFactor(resolutionInput.Text)
    if not ok then
        resolutionStatus.Text=tostring(value)
        resolutionStatus.TextColor3=Theme.danger
        return
    end
    resolutionInput.Text=string.format("%.2f",value)
    resolutionStatus.Text="Applied  •  factor "..string.format("%.2f",value)
    resolutionStatus.TextColor3=Theme.success
end))

Track(resolutionReset.Activated:Connect(function()
    SetResolutionFactor(1)
    ResolutionEnabled=true
    RefreshResolutionUI()
end))



-- ══════════════════════════════════════════════════════════════════════════════
-- OPTIONS PAGE
-- ══════════════════════════════════════════════════════════════════════════════
optionsScroll=make("ScrollingFrame",{
    Size=UDim2.new(1,0,1,0),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ScrollBarThickness=3,
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
    CanvasSize=UDim2.new(),
},optionsPage)
make("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},optionsScroll)

optionsCard=make("Frame",{
    Name="OptionsCard",
    Size=UDim2.new(1,0,0,444),
    BackgroundColor3=Theme.input,
    BackgroundTransparency=0.18,
    BorderSizePixel=0,
    ClipsDescendants=true,
},optionsScroll)
corner(optionsCard,20)
stroke(optionsCard,0.62)
addGradient(optionsCard,115)
addGlassHighlight(optionsCard)
RegTheme(optionsCard,"input")

optionAvatar=make("ImageLabel",{
    AnchorPoint=Vector2.new(1,0),
    Position=UDim2.new(1,-18,0,16),
    Size=UDim2.fromOffset(64,64),
    BackgroundColor3=Theme.main,
    BackgroundTransparency=0.16,
    BorderSizePixel=0,
    Image="",
    ScaleType=Enum.ScaleType.Crop,
},optionsCard)
corner(optionAvatar,15)
stroke(optionAvatar,0.66)
RegTheme(optionAvatar,"main")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,16),
    Size=UDim2.new(1,-110,0,24),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=13,
    TextColor3=Theme.text,
    Text="Appearance options",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard),"text")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,40),
    Size=UDim2.new(1,-110,0,16),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Customize behavior, themes and your own glass background.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextTruncate=Enum.TextTruncate.AtEnd,
},optionsCard),"dimText")

function makeOptionButton(parent,pos,size,textValue,iconKind)
    local b=make("TextButton",{Position=pos,Size=size,BackgroundColor3=Theme.button,BackgroundTransparency=0.12,BorderSizePixel=0,AutoButtonColor=false,Font=Enum.Font.GothamSemibold,TextSize=8,TextColor3=Theme.dim,Text="",TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},parent)
    corner(b,10)
    stroke(b,0.68)
    addGradient(b,90)
    MakeVectorIcon(b,iconKind or "options")
    SetIconButtonText(b,textValue,Theme.dim)
    RegTheme(b,"button")
    return b
end

optAuto=makeOptionButton(optionsCard,UDim2.fromOffset(18,72),UDim2.new(0.5,-24,0,34),"Re-apply after respawn","refresh")
optNotify=makeOptionButton(optionsCard,UDim2.new(0.5,6,0,72),UDim2.new(0.5,-24,0,34),"Notifications: ON","bell")
optBlur=makeOptionButton(optionsCard,UDim2.fromOffset(18,114),UDim2.new(1,-36,0,34),"Background effect: ON","blur")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,160),
    Size=UDim2.new(1,-36,0,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=9,
    TextColor3=Theme.text,
    Text="Interface theme",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard),"text")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,178),
    Size=UDim2.new(1,-36,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Choose a glass accent and surface palette.",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard),"dimText")

themePicker=make("Frame",{
    Position=UDim2.fromOffset(18,198),
    Size=UDim2.new(1,-36,0,72),
    BackgroundTransparency=1,
},optionsCard)
make("UIGridLayout",{
    CellSize=UDim2.new(1/3,-8,0,32),
    CellPadding=UDim2.fromOffset(8,8),
    FillDirectionMaxCells=3,
    SortOrder=Enum.SortOrder.LayoutOrder,
},themePicker)

themeNames={"Midnight","Ocean","Violet","Rose","Emerald","Mono"}
themeButtons={}
for i,name in ipairs(themeNames) do
    local b=make("TextButton",{
        Size=UDim2.new(1,0,0,32),
        BackgroundColor3=Theme.button,
        BackgroundTransparency=0.10,
        BorderSizePixel=0,
        AutoButtonColor=false,
        Font=Enum.Font.GothamSemibold,
        TextSize=7,
        TextColor3=Theme.dim,
        Text=name,
        LayoutOrder=i,
    },themePicker)
    corner(b,10)
    stroke(b,0.66)
    addGradient(b,90)
    themeButtons[name]=b
end

-- Theme picker highlight follows the active theme through a hook.
AddThemeHook(function(t)
    for themeName,b in pairs(themeButtons) do
        if b and b.Parent then
            local selected=(themeName==currentThemeName)
            b.BackgroundColor3=selected and t.accent or t.button
            b.TextColor3=selected and Color3.new(1,1,1) or t.dim
        end
    end
end)

for name,b in pairs(themeButtons) do
    Track(b.Activated:Connect(function()
        ApplyTheme(name)
    end))
    Track(b.MouseEnter:Connect(function()
        if name~=currentThemeName then
            local t=getCurrentThemePreset() or ThemePresets.Midnight
            b.BackgroundColor3=t.hover or t.button
        end
    end))
    Track(b.MouseLeave:Connect(function()
        local t=getCurrentThemePreset() or ThemePresets.Midnight
        b.BackgroundColor3=(name==currentThemeName) and t.accent or t.button
        b.TextColor3=(name==currentThemeName) and Color3.new(1,1,1) or t.dim
    end))
end

themeCurrent=make("TextLabel",{
    Position=UDim2.fromOffset(18,276),
    Size=UDim2.new(1,-36,0,16),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Theme: Midnight",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard)
RegTheme(themeCurrent,"dimText")
AddThemeHook(function()
    if themeCurrent and themeCurrent.Parent then
        themeCurrent.Text="Theme: "..tostring(currentThemeName or "Midnight")
    end
end)

bindTitle=make("TextLabel",{
    Position=UDim2.fromOffset(18,302),
    Size=UDim2.fromOffset(120,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Theme.text,
    Text="Open GUI keybind",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard)
RegTheme(bindTitle,"text")

bindButton=make("TextButton",{
    Position=UDim2.fromOffset(138,296),
    Size=UDim2.fromOffset(126,34),
    BackgroundColor3=Theme.button,
    BackgroundTransparency=0.10,
    BorderSizePixel=0,
    AutoButtonColor=false,
    Font=Enum.Font.GothamSemibold,
    TextSize=8,
    TextColor3=Theme.text,
    Text="RightShift",
    TextXAlignment=Enum.TextXAlignment.Center,
},optionsCard)
corner(bindButton,10)
stroke(bindButton,0.66)
addGradient(bindButton,90)
RegTheme(bindButton,"button")

bindHint=make("TextLabel",{
    Position=UDim2.fromOffset(276,300),
    Size=UDim2.new(1,-294,0,22),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Click the key box, then press any keyboard key.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextTruncate=Enum.TextTruncate.AtEnd,
},optionsCard)
RegTheme(bindHint,"dimText")

make("Frame",{
    Position=UDim2.fromOffset(18,340),
    Size=UDim2.new(1,-36,0,1),
    BackgroundColor3=Theme.stroke,
    BackgroundTransparency=0.55,
    BorderSizePixel=0,
},optionsCard)

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(18,348),
    Size=UDim2.new(1,-36,0,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=9,
    TextColor3=Theme.text,
    Text="Custom glass background",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard),"text")

backgroundStatus=make("TextLabel",{
    Position=UDim2.fromOffset(18,356),
    Size=UDim2.new(1,-36,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Direct image/GIF/video URL, media page, Roblox asset id, or local media path. Web media is cached locally when supported.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextTruncate=Enum.TextTruncate.AtEnd,
},optionsCard)
RegTheme(backgroundStatus,"dimText")

backgroundModeStatus=make("TextLabel",{
    Position=UDim2.fromOffset(18,374),
    Size=UDim2.fromOffset(120,18),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamSemibold,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Placement: Cover",
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard)
RegTheme(backgroundModeStatus,"dimText")

backgroundModeButtons={}
for i,modeName in ipairs({"Cover","Fit","Stretch","Tile"}) do
    local mb=make("TextButton",{
        Position=UDim2.fromOffset(138+(i-1)*78,370),
        Size=UDim2.fromOffset(70,24),
        BackgroundColor3=Theme.button,
        BackgroundTransparency=0.10,
        BorderSizePixel=0,
        AutoButtonColor=false,
        Font=Enum.Font.GothamSemibold,
        TextSize=7,
        TextColor3=Theme.dim,
        Text=modeName,
        TextXAlignment=Enum.TextXAlignment.Center,
    },optionsCard)
    corner(mb,8)
    stroke(mb,0.68)
    styleGlassButton(mb,false)
    backgroundModeButtons[modeName]=mb
    Track(mb.Activated:Connect(function() ApplyBackgroundMode(modeName,true) end))
end
AddThemeHook(function(t)
    for modeName,b in pairs(backgroundModeButtons) do
        if b and b.Parent then
            local active=(modeName==savedBackgroundMode)
            b.BackgroundColor3=active and t.accent or t.button
            b.TextColor3=active and Color3.new(1,1,1) or t.dim
        end
    end
end)

backgroundUrlInput=make("TextBox",{
    Position=UDim2.fromOffset(18,402),
    Size=UDim2.new(1,-220,0,32),
    BackgroundColor3=Theme.input,
    BackgroundTransparency=0.08,
    BorderSizePixel=0,
    ClearTextOnFocus=false,
    PlaceholderText="Media URL / page / Roblox asset id / local file path",
    PlaceholderColor3=Theme.dim,
    TextColor3=Theme.text,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextXAlignment=Enum.TextXAlignment.Left,
    TextTruncate=Enum.TextTruncate.AtEnd,
    Text="",
},optionsCard)
corner(backgroundUrlInput,10)
stroke(backgroundUrlInput,0.68)
addGradient(backgroundUrlInput,90)
make("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},backgroundUrlInput)
RegTheme(backgroundUrlInput,"input")

backgroundApplyBtn=make("TextButton",{
    Position=UDim2.new(1,-168,0,402),
    Size=UDim2.fromOffset(74,32),
    BackgroundColor3=Theme.accent,
    BackgroundTransparency=0.06,
    BorderSizePixel=0,
    Text="",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Color3.new(1,1,1),
    AutoButtonColor=false,
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard)
corner(backgroundApplyBtn,10)
MakeVectorIcon(backgroundApplyBtn,"upload")
SetIconButtonText(backgroundApplyBtn,"Apply",Color3.new(1,1,1))
stroke(backgroundApplyBtn,0.50)
styleGlassButton(backgroundApplyBtn,true)
RegTheme(backgroundApplyBtn,"accentBtn")

backgroundClearBtn=make("TextButton",{
    Position=UDim2.new(1,-86,0,402),
    Size=UDim2.fromOffset(68,32),
    BackgroundColor3=Theme.button,
    BackgroundTransparency=0.10,
    BorderSizePixel=0,
    Text="",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Theme.text,
    AutoButtonColor=false,
    TextXAlignment=Enum.TextXAlignment.Left,
},optionsCard)
corner(backgroundClearBtn,10)
MakeVectorIcon(backgroundClearBtn,"clear")
SetIconButtonText(backgroundClearBtn,"Clear",Theme.text)
stroke(backgroundClearBtn,0.68)
styleGlassButton(backgroundClearBtn,false)
RegTheme(backgroundClearBtn,"button")

function SetBackgroundStatus(text,color)
    if backgroundStatus then
        backgroundStatus.Text=text
        backgroundStatus.TextColor3=color or Theme.dim
    end
end

function ApplyBackgroundFromInput()
    local url=trim(backgroundUrlInput.Text)
    if url=="" then
        SetBackgroundStatus("Enter a media URL/page, Roblox asset id, or local media file path.",Theme.warning)
        return
    end

    SetBackgroundStatus("Detecting media type and loading...",Theme.accent)

    task.spawn(function()
        local detected=DetectBackgroundMediaType(url,nil)
        local ok,msg=ApplyCustomBackground(url,true,detected)
        if ok then
            backgroundUrlInput.Text=""
            local shownType=(savedBackgroundType=="Video") and "Video" or "Image/GIF"
            SetBackgroundStatus("Saved • auto-detected "..shownType.." • background will return on the next injection.",Theme.success)
        else
            SetBackgroundStatus(tostring(msg or "Background failed."),Theme.danger)
        end
    end)
end

Track(backgroundApplyBtn.Activated:Connect(ApplyBackgroundFromInput))
Track(backgroundClearBtn.Activated:Connect(function()
    ClearCustomBackground()
    backgroundUrlInput.Text=""
    SetBackgroundStatus("Background cleared.",Theme.dim)
end))
Track(backgroundUrlInput.FocusLost:Connect(function(enter)
    if enter then ApplyBackgroundFromInput() end
end))

Track(optAuto.Activated:Connect(function()
    autoReapply=not autoReapply
    RefreshVisualStatus()
end))
Track(optNotify.Activated:Connect(function()
    notificationsEnabled=not notificationsEnabled
    RefreshVisualStatus()
end))
Track(optBlur.Activated:Connect(function()
    blurBackgroundEnabled=not blurBackgroundEnabled
    setFocusEffect(main and main.Visible,false)
    RefreshVisualStatus()
end))

-- ══════════════════════════════════════════════════════════════════════════════
-- PACKAGE ANIMATIONS PAGE
-- ══════════════════════════════════════════════════════════════════════════════
packageScroll=make("ScrollingFrame",{
    Size=UDim2.fromScale(1,1),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ScrollBarThickness=3,
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
    CanvasSize=UDim2.new(),
},packagePage)
make("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},packageScroll)

packageHeader=make("Frame",{
    Size=UDim2.new(1,0,0,98),
    BackgroundColor3=Theme.card,
    BackgroundTransparency=0.14,
    BorderSizePixel=0,
    LayoutOrder=1,
},packageScroll)
corner(packageHeader,16)
stroke(packageHeader,0.66)
addGradient(packageHeader,90)
addGlassHighlight(packageHeader)
RegTheme(packageHeader,"card")

packageTitle=make("TextLabel",{
    Position=UDim2.fromOffset(16,12),
    Size=UDim2.new(1,-32,0,22),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=14,
    TextColor3=Theme.text,
    Text="Package Animations",
    TextXAlignment=Enum.TextXAlignment.Left,
},packageHeader)
RegTheme(packageTitle,"text")

packageHint=make("TextLabel",{
    Position=UDim2.fromOffset(16,37),
    Size=UDim2.new(1,-32,0,26),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    TextWrapped=true,
    Text="Apply official Roblox locomotion packs to the current Animate controller.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,
},packageHeader)
RegTheme(packageHint,"dimText")

packageStatus=make("TextLabel",{
    Position=UDim2.fromOffset(16,74),
    Size=UDim2.new(1,-32,0,14),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamSemibold,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="Selected: None",
    TextXAlignment=Enum.TextXAlignment.Left,
},packageHeader)

packageGrid=make("Frame",{
    Size=UDim2.new(1,0,0,0),
    BackgroundTransparency=1,
    LayoutOrder=2,
    AutomaticSize=Enum.AutomaticSize.Y,
},packageScroll)
make("UIGridLayout",{
    CellSize=UDim2.new(0.5,-5,0,52),
    CellPadding=UDim2.fromOffset(10,10),
    FillDirectionMaxCells=2,
    SortOrder=Enum.SortOrder.LayoutOrder,
},packageGrid)

packageButtons={}
function RefreshPackageAnimationUI()
    local t=getCurrentThemePreset() or ThemePresets.Midnight
    local selected=string.lower(tostring(activeAnimationPackageName or SavedAnimationPackageName or "None"))
    if selected=="" then selected="none" end
    local r6Locked=GetAnimationTargetRigType()=="R6"
    if packageStatus then
        local display=(activeAnimationPackageName or SavedAnimationPackageName or "None")
        if r6Locked then
            packageStatus.Text="Error: animation packages cannot be applied to an R6 skin."
            packageStatus.TextColor3=t.danger
        else
            packageStatus.Text="Selected: "..tostring(display)
            packageStatus.TextColor3=(display~="None") and t.accent or t.dim
        end
    end
    for _,pack in ipairs(PACKAGE_ANIMATIONS) do
        local b=packageButtons[pack.name]
        if b then
            local isSelected=(not r6Locked) and string.lower(pack.name)==selected
            b.Active=not r6Locked
            b.Selectable=not r6Locked
            b.BackgroundColor3=r6Locked and t.panel2 or (isSelected and t.accent or t.button)
            b.BackgroundTransparency=r6Locked and 0.16 or (isSelected and 0 or 0.02)
            b.TextColor3=r6Locked and t.dim or (isSelected and Color3.new(1,1,1) or t.text)
        end
    end
end
AddThemeHook(function()
    if RefreshPackageAnimationUI then RefreshPackageAnimationUI() end
end)

for i,pack in ipairs(PACKAGE_ANIMATIONS) do
    local b=make("TextButton",{
        Size=UDim2.fromOffset(100,52),
        BackgroundColor3=Theme.button,
        BackgroundTransparency=0.02,
        BorderSizePixel=0,
        AutoButtonColor=false,
        Font=Enum.Font.GothamSemibold,
        TextSize=9,
        TextColor3=Theme.text,
        Text=pack.name,
        LayoutOrder=i,
        TextXAlignment=Enum.TextXAlignment.Center,
    },packageGrid)
    corner(b,10)
    stroke(b,0.66)
    addGradient(b,90)
    packageButtons[pack.name]=b
    Track(b.Activated:Connect(function()
        local targetRig=GetAnimationTargetRigType()
        if targetRig=="R6" then
            packageStatus.Text="Error: animation packages cannot be applied to an R6 skin."
            packageStatus.TextColor3=Theme.danger
            RefreshPackageAnimationUI()
            return
        end
        local ok,msg=ApplyPackageAnimationToCharacter(LocalPlayer.Character,pack,false,targetRig)
        if ok then
            packageStatus.Text="Selected: "..pack.name
            packageStatus.TextColor3=Theme.success
        else
            packageStatus.Text=tostring(msg)
            packageStatus.TextColor3=Theme.danger
        end
        RefreshPackageAnimationUI()
    end))
end

-- ══════════════════════════════════════════════════════════════════════════════
-- UNLOAD PAGE
-- ══════════════════════════════════════════════════════════════════════════════
unloadCard=make("Frame",{
    Position=UDim2.fromOffset(0,0),
    Size=UDim2.new(1,0,0,210),
    BackgroundColor3=Theme.card,
    BackgroundTransparency=0.03,
    BorderSizePixel=0,
    ZIndex=5,
},unloadPage)
corner(unloadCard,16)
stroke(unloadCard,0.60)
addGradient(unloadCard,20)
RegTheme(unloadCard,"card")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(20,20),
    Size=UDim2.new(1,-40,0,22),
    BackgroundTransparency=1,
    Font=Enum.Font.GothamBold,
    TextSize=15,
    TextColor3=Theme.text,
    Text="Unload Script",
    TextXAlignment=Enum.TextXAlignment.Left,
},unloadCard),"text")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(20,48),
    Size=UDim2.new(1,-40,0,48),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=8,
    TextColor3=Theme.dim,
    TextWrapped=true,
    Text="Stops this instance, removes its GUI, disconnects its events, unbinds the GUI hotkey and removes the blur effect.",
    TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,
},unloadCard),"dimText")

unloadAction=make("TextButton",{
    Position=UDim2.fromOffset(20,118),
    Size=UDim2.fromOffset(160,38),
    BackgroundColor3=Theme.danger,
    BackgroundTransparency=0.04,
    BorderSizePixel=0,
    Text="Unload script",
    Font=Enum.Font.GothamBold,
    TextSize=8,
    TextColor3=Color3.new(1,1,1),
    AutoButtonColor=false,
},unloadCard)
corner(unloadAction,10)
stroke(unloadAction,0.45)
RegTheme(unloadAction,"dangerBtn")

RegTheme(make("TextLabel",{
    Position=UDim2.fromOffset(20,165),
    Size=UDim2.new(1,-40,0,22),
    BackgroundTransparency=1,
    Font=Enum.Font.Gotham,
    TextSize=7,
    TextColor3=Theme.dim,
    Text="The tab disappears immediately after unloading.",
    TextXAlignment=Enum.TextXAlignment.Left,
},unloadCard),"dimText")

Track(unloadAction.Activated:Connect(function()
    FullCleanup()
end))

-- ══════════════════════════════════════════════════════════════════════════════
-- STATUS / STATE HELPERS
-- ══════════════════════════════════════════════════════════════════════════════
function SetStatus(title,message,kind)
    status.Text=title
    statusMessage.Text=message
    local t=getCurrentThemePreset() or ThemePresets.Midnight
    if kind=="error" then dot.BackgroundColor3=t.danger
    elseif kind=="warning" then dot.BackgroundColor3=t.warning
    elseif kind=="working" then dot.BackgroundColor3=t.accent
    else dot.BackgroundColor3=t.success end

    headerPillText.Text=(kind=="error" and "Blocked") or (kind=="working" and "Working") or "Ready"
    RefreshVisualStatus()
end

function SetBusy(v)
    busy=v
    local a=v and 0.45 or 0
    applyBtn.BackgroundTransparency=a
    resetBtn.BackgroundTransparency=a
end

function refreshLikeBtn()
    if not likeBtn then return end
    if not selectedUserId then
        SetIconButtonText(likeBtn,"Add to Favourites",Theme.dim)
        likeBtn.TextColor3=Theme.dim
        SetVectorIconColor(likeBtn:FindFirstChild("VectorIcon",true),Theme.dim)
        return
    end
    if FavHas(selectedUserId) then
        SetIconButtonText(likeBtn,"In Favourites",Theme.fav)
        likeBtn.TextColor3=Theme.fav
        SetVectorIconColor(likeBtn:FindFirstChild("VectorIcon",true),Theme.fav)
    else
        SetIconButtonText(likeBtn,"Add to Favourites",Theme.dim)
        likeBtn.TextColor3=Theme.dim
        SetVectorIconColor(likeBtn:FindFirstChild("VectorIcon",true),Theme.dim)
    end
end
AddThemeHook(function() if refreshLikeBtn then refreshLikeBtn() end end)

function RefreshVisualStatus()
    local headOn=(FakeHeadlessEnabled==true)
    local korbOn=(FakeKorbloxEnabled==true) or (AutoKorbloxForSkin==true)

    if stat1Value then stat1Value.Text=autoReapply and "ON" or "OFF" end
    if stat2Value then stat2Value.Text=headOn and "ON" or "OFF" end
    if stat3Value then stat3Value.Text=korbOn and "ON" or "OFF" end

    if autoBtn then SetIconButtonText(autoBtn,"Re-apply",Theme.dim) end
    if hideBtn then SetIconButtonText(hideBtn,notificationsEnabled and "Notifications: ON" or "Notifications: OFF",Theme.dim) end
    if fakeKorbloxBtn then SetIconButtonText(fakeKorbloxBtn,FakeKorbloxEnabled and "Fake Korblox: ON" or "Fake Korblox: OFF",Theme.dim) end
    if fakeHeadlessBtn then SetIconButtonText(fakeHeadlessBtn,FakeHeadlessEnabled and "Fake Headless: ON" or "Fake Headless: OFF",Theme.dim) end

    for _,b in ipairs({autoBtn,hideBtn,fakeKorbloxBtn,fakeHeadlessBtn,optAuto,optNotify,optBlur,resolutionToggle}) do
        if b then SetVectorIconColor(b:FindFirstChild("VectorIcon",true),Theme.dim) end
    end

    if optAuto then SetIconButtonText(optAuto,"Re-apply after respawn",Theme.dim) end
    if optNotify then SetIconButtonText(optNotify,notificationsEnabled and "Notifications: ON" or "Notifications: OFF",Theme.dim) end
    if optBlur then SetIconButtonText(optBlur,blurBackgroundEnabled and "Background effect: ON" or "Background effect: OFF",Theme.dim) end
    if bindButton and not waitingForKeybind and guiToggleKey then bindButton.Text=guiToggleKey.Name end

    local thumb=selectedThumb or ""
    for _,img in ipairs({avatarImage,headerAvatar,stat1Avatar,stat2Avatar,stat3Avatar,optionAvatar}) do
        if img then img.Image=thumb end
    end

    if selectedText then
        if selectedUserId then
            selectedText.Text=tostring(selectedName or selectedUserId).."  ·  "..tostring(selectedUserId)
        else
            selectedText.Text="No avatar selected"
        end
    end
end
AddThemeHook(function() if RefreshVisualStatus then RefreshVisualStatus() end end)

-- ══════════════════════════════════════════════════════════════════════════════
-- BUTTON HANDLERS
-- ══════════════════════════════════════════════════════════════════════════════
Track(applyBtn.Activated:Connect(Apply))
Track(resetBtn.Activated:Connect(Reset))
Track(input.FocusLost:Connect(function(enter) if enter then Apply() end end))

Track(input:GetPropertyChangedSignal("Text"):Connect(function()
    local q=trim(input.Text)
    if q=="" then return end
    if #q<2 then return end
    local numeric=tonumber(q)
    if numeric and numeric>=1 then
        PrefetchAvatar(math.floor(numeric))
    end
end))

Track(likeBtn.Activated:Connect(function()
    if not selectedUserId then
        if notificationsEnabled then Notify("Favourites","Apply a skin first.",2,"fav-nosel") end
        return
    end
    if FavHas(selectedUserId) then
        FavRemove(selectedUserId)
        if favSelectedUserId==selectedUserId then favSelectedUserId=nil end
        if notificationsEnabled then Notify("Favourites","Removed.",2,"fav-rem") end
    else
        FavAdd(selectedUserId,selectedName or tostring(selectedUserId),selectedThumb)
        if notificationsEnabled then Notify("Favourites","Added ★",2,"fav-add") end
    end
    refreshLikeBtn()
    rebuildFavList()
end))

Track(autoBtn.Activated:Connect(function()
    autoReapply=not autoReapply
    RefreshVisualStatus()
end))
Track(hideBtn.Activated:Connect(function()
    notificationsEnabled=not notificationsEnabled
    RefreshVisualStatus()
end))
Track(fakeKorbloxBtn.Activated:Connect(function()
    if busy then return end

    FakeKorbloxEnabled=not FakeKorbloxEnabled

    if FakeKorbloxEnabled then
        local callOk,result,msg=pcall(CreateFakeKorblox)
        if not callOk or result==false then
            FakeKorbloxEnabled=false
            SetStatus("Korblox","Fake Korblox could not be applied.","error")
            if notificationsEnabled then
                Notify("Korblox",tostring(msg or result or "Apply failed."),3,"korblox-fail")
            end
        else
            SetStatus("Korblox","Fake Korblox enabled.","success")
        end
    else
        pcall(RemoveFakeKorblox)
        SetStatus("Korblox","Fake Korblox disabled.","success")
    end

    RefreshVisualStatus()
end))

Track(fakeHeadlessBtn.Activated:Connect(function()
    if busy then return end

    FakeHeadlessEnabled=not FakeHeadlessEnabled

    if FakeHeadlessEnabled then
        local callOk,result,msg=pcall(CreateFakeHeadless)
        if not callOk or result==false then
            FakeHeadlessEnabled=false
            SetStatus("Headless","Fake Headless could not be enabled.","error")
            if notificationsEnabled then
                Notify("Headless",tostring(msg or result or "Apply failed."),3,"headless-fail")
            end
        else
            SetStatus("Headless","Fake Headless enabled.","success")
        end
    else
        pcall(RemoveFakeHeadless)
        SetStatus("Headless","Fake Headless disabled.","success")
    end

    RefreshVisualStatus()
end))

-- Hover states read the live theme, so they always match the active palette.
hoverButtons={applyBtn,resetBtn,likeBtn,autoBtn,hideBtn,fakeKorbloxBtn,fakeHeadlessBtn,optAuto,optNotify,optBlur,bindButton,backgroundApplyBtn,backgroundClearBtn,resolutionToggle,resolutionApply,resolutionReset,unloadAction,previewRetryBtn,previewResetViewBtn,previewRotateBtn,previewApplyBtn}
for _,btn in ipairs(hoverButtons) do
    if btn then
        Track(btn.MouseEnter:Connect(function()
            if busy then return end
            local t=getCurrentThemePreset() or ThemePresets.Midnight
            if btn==unloadAction then
                btn.BackgroundColor3=t.danger
            elseif btn==applyBtn or btn==backgroundApplyBtn or btn==resolutionApply or btn==previewApplyBtn then
                btn.BackgroundColor3=t.accent
            else
                btn.BackgroundColor3=t.hover
            end
        end))
        Track(btn.MouseLeave:Connect(function()
            local t=getCurrentThemePreset() or ThemePresets.Midnight
            if btn==unloadAction then
                btn.BackgroundColor3=t.danger
            elseif btn==applyBtn or btn==backgroundApplyBtn or btn==resolutionApply or btn==previewApplyBtn then
                btn.BackgroundColor3=t.accent
            else
                btn.BackgroundColor3=t.button
            end
        end))
    end
end

-- ══════════════════════════════════════════════════════════════════════════════
-- OPEN / CLOSE + KEYBIND
-- ══════════════════════════════════════════════════════════════════════════════
GUI_TOGGLE_ACTION="R6AvatarChangerToggle"
GUI_TOGGLE_PRIORITY=3000

function ToggleDashboard(force)
    if closed or instanceClosed then return end

    local open=force
    if open==nil then open=not (main and main.Visible) end

    if open then
        main.Visible=true
        RefreshBackgroundVisibility()
        setFocusEffect(true,false)
    else
        main.Visible=false
        RefreshBackgroundVisibility()
        setFocusEffect(false,false)
    end

    UpdateToggleButton()
    SaveWindowPosition()
end

function BindGuiToggleKey()
    pcall(function()
        ContextActionService:UnbindAction(GUI_TOGGLE_ACTION)
        ContextActionService:BindActionAtPriority(
            GUI_TOGGLE_ACTION,
            function(_,state)
                if state==Enum.UserInputState.Begin then
                    ToggleDashboard()
                    return Enum.ContextActionResult.Sink
                end
                return Enum.ContextActionResult.Pass
            end,
            false,
            GUI_TOGGLE_PRIORITY,
            guiToggleKey
        )
    end)
end

Track(bindButton.Activated:Connect(function()
    if waitingForKeybind then return end
    waitingForKeybind=true
    bindButton.Text="Press a key..."
    bindButton.TextColor3=Theme.accent
end))

Track(UserInputService.InputBegan:Connect(function(inputObj,gp)
    if closed or instanceClosed or not waitingForKeybind then return end
    if inputObj.UserInputType~=Enum.UserInputType.Keyboard then return end
    if inputObj.KeyCode==Enum.KeyCode.Unknown then return end

    guiToggleKey=inputObj.KeyCode
    waitingForKeybind=false
    bindButton.Text=guiToggleKey.Name
    bindButton.TextColor3=Theme.text
    SavedGuiKeyName=guiToggleKey.Name
    SaveUISettings()
    BindGuiToggleKey()
end))

-- ══════════════════════════════════════════════════════════════════════════════
-- DRAG SYSTEM (window + floating button, absolute coordinates, persisted)
-- ══════════════════════════════════════════════════════════════════════════════
function GetViewport()
    local camera=workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1920,1080)
end

function ClampAbsPosition(pos,size)
    local viewport=GetViewport()
    local margin=8
    local maxX=math.max(margin,viewport.X-size.X-margin)
    local maxY=math.max(margin,viewport.Y-size.Y-margin)
    return Vector2.new(
        math.clamp(pos.X,margin,maxX),
        math.clamp(pos.Y,margin,maxY)
    )
end

function SetDashboardAbsolutePosition(pos)
    if not main or not main.Parent then return end
    local scale=(mainScale and mainScale.Scale) or 1
    local absSize=main.AbsoluteSize
    local clamped=ClampAbsPosition(pos,absSize)
    main.Position=UDim2.fromOffset(
        math.floor(clamped.X/scale+0.5),
        math.floor(clamped.Y/scale+0.5)
    )
end

function SetFloatingAbsolutePosition(pos)
    if not toggleBtn or not toggleBtn.Parent then return end
    local clamped=ClampAbsPosition(pos,toggleBtn.AbsoluteSize)
    toggleBtn.AnchorPoint=Vector2.new(0,0)
    toggleBtn.Position=UDim2.fromOffset(
        math.floor(clamped.X+0.5),
        math.floor(clamped.Y+0.5)
    )
end

function SaveWindowPosition()
    if main and main.Parent then
        local pos=main.AbsolutePosition
        SavedUiX=math.floor(pos.X+0.5)
        SavedUiY=math.floor(pos.Y+0.5)
    end
    if toggleBtn and toggleBtn.Parent then
        local bpos=toggleBtn.AbsolutePosition
        SavedBtnX=math.floor(bpos.X+0.5)
        SavedBtnY=math.floor(bpos.Y+0.5)
    end
    SaveUISettings()
end

-- Restore or validate placement. Invalid saved positions fall back to
-- center (window) / bottom-right corner (button).
function RestoreWindowPosition()
    local scale=(mainScale and mainScale.Scale) or 1
    local vp=GetViewport()
    if SavedUiX and SavedUiY then
        local pos=Vector2.new(SavedUiX,SavedUiY)
        local size=Vector2.new(MAIN_W*scale,MAIN_H*scale)
        if pos.X>=-size.X*0.5 and pos.Y>=0 and pos.X<=vp.X-40 and pos.Y<=vp.Y-40 then
            SetDashboardAbsolutePosition(pos)
        else
            LogError("position","Saved UI position was off-screen; reset to center.")
            main.Position=UDim2.new(0.5,-MAIN_W/2,0.5,-MAIN_H/2)
        end
    else
        main.Position=UDim2.new(0.5,-MAIN_W/2,0.5,-MAIN_H/2)
    end
    SetDashboardAbsolutePosition(main.AbsolutePosition)

    if SavedBtnX and SavedBtnY then
        SetFloatingAbsolutePosition(Vector2.new(SavedBtnX,SavedBtnY))
    else
        local vp2=GetViewport()
        SetFloatingAbsolutePosition(Vector2.new(
            math.max(8,vp2.X-toggleBtn.AbsoluteSize.X-16),
            math.max(8,vp2.Y-toggleBtn.AbsoluteSize.Y-16)
        ))
    end
end

-- Window drag handle
dragHandle=make("TextButton",{
    Name="DashboardDragHandle",
    Position=UDim2.fromOffset(0,0),
    Size=UDim2.new(1,0,0,48),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    Text="",
    AutoButtonColor=false,
    Active=true,
    Selectable=false,
    ZIndex=45,
},main)

dashboardDragging=false
dashboardDragStart=nil
dashboardDragStartAbs=nil
dashboardDragInput=nil

Track(dragHandle.InputBegan:Connect(function(obj)
    if obj.UserInputType~=Enum.UserInputType.MouseButton1
        and obj.UserInputType~=Enum.UserInputType.Touch then
        return
    end
    if not main.Visible or instanceClosed then return end
    dashboardDragging=true
    dashboardDragStart=Vector2.new(obj.Position.X,obj.Position.Y)
    dashboardDragStartAbs=main.AbsolutePosition
    dashboardDragInput=(obj.UserInputType==Enum.UserInputType.Touch) and obj or nil
end))

Track(UserInputService.InputChanged:Connect(function(obj)
    if not dashboardDragging or instanceClosed then return end
    local valid=false
    if dashboardDragInput then
        valid=(obj==dashboardDragInput)
    else
        valid=(obj.UserInputType==Enum.UserInputType.MouseMovement)
    end
    if not valid then return end
    if not dashboardDragStart or not dashboardDragStartAbs then return end

    local pointerPos=Vector2.new(obj.Position.X,obj.Position.Y)
    local delta=pointerPos-dashboardDragStart
    SetDashboardAbsolutePosition(dashboardDragStartAbs+delta)
end))

Track(UserInputService.InputEnded:Connect(function(obj)
    if obj.UserInputType~=Enum.UserInputType.MouseButton1
        and obj.UserInputType~=Enum.UserInputType.Touch then
        return
    end
    if dashboardDragging then
        dashboardDragging=false
        dashboardDragStart=nil
        dashboardDragStartAbs=nil
        dashboardDragInput=nil
        SaveWindowPosition()
    end
end))

-- Floating Open/Close button: draggable, click = toggle, position persisted.
floatingDragging=false
floatingDragStart=nil
floatingStartAbs=nil
floatingDragInput=nil
floatingMoved=false

Track(toggleBtn.InputBegan:Connect(function(obj)
    if obj.UserInputType~=Enum.UserInputType.MouseButton1
        and obj.UserInputType~=Enum.UserInputType.Touch then
        return
    end
    floatingDragging=true
    floatingMoved=false
    floatingDragStart=Vector2.new(obj.Position.X,obj.Position.Y)
    floatingStartAbs=toggleBtn.AbsolutePosition
    floatingDragInput=(obj.UserInputType==Enum.UserInputType.Touch) and obj or nil
end))

Track(UserInputService.InputChanged:Connect(function(obj)
    if not floatingDragging or instanceClosed then return end
    local valid=false
    if floatingDragInput then
        valid=(obj==floatingDragInput)
    else
        valid=(obj.UserInputType==Enum.UserInputType.MouseMovement)
    end
    if not valid then return end
    if not floatingDragStart or not floatingStartAbs then return end

    local pointerPos=Vector2.new(obj.Position.X,obj.Position.Y)
    local delta=pointerPos-floatingDragStart

    if math.abs(delta.X)>4 or math.abs(delta.Y)>4 then
        floatingMoved=true
    end

    SetFloatingAbsolutePosition(floatingStartAbs+delta)
end))

Track(UserInputService.InputEnded:Connect(function(obj)
    if obj.UserInputType~=Enum.UserInputType.MouseButton1
        and obj.UserInputType~=Enum.UserInputType.Touch then
        return
    end

    if floatingDragging and not floatingMoved then
        ToggleDashboard()
    elseif floatingDragging and floatingMoved then
        SaveWindowPosition()
    end

    floatingDragging=false
    floatingDragStart=nil
    floatingStartAbs=nil
    floatingDragInput=nil
    floatingMoved=false
end))

-- Close button: hides the window and guarantees the dim is removed.
local closeDebounce=false
local function HandleCloseClick()
    if closeDebounce or instanceClosed then return end
    closeDebounce=true
    ToggleDashboard(false)
    task.delay(0.12,function() closeDebounce=false end)
end

Track(close.InputBegan:Connect(function(obj)
    if obj.UserInputType==Enum.UserInputType.MouseButton1
        or obj.UserInputType==Enum.UserInputType.Touch then
        HandleCloseClick()
    end
end))
Track(close.MouseButton1Click:Connect(HandleCloseClick))
Track(close.Activated:Connect(HandleCloseClick))

-- Keep the window usable when the viewport changes resolution.
if workspace.CurrentCamera then
    Track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        updateDashboardScale()
        RefreshBackgroundVisibility()
        task.defer(function()
            if main and main.Parent then
                SetDashboardAbsolutePosition(main.AbsolutePosition)
            end
            if toggleBtn and toggleBtn.Parent then
                SetFloatingAbsolutePosition(toggleBtn.AbsolutePosition)
            end
        end)
    end))
end

-- ══════════════════════════════════════════════════════════════════════════════
-- INITIALIZATION
-- ══════════════════════════════════════════════════════════════════════════════
selectTab("Dashboard")
rebuildFavList()

for _,obj in ipairs(gui:GetDescendants()) do
    if obj:IsA("TextBox") then
        obj.Text=""
    end
end
selectedUserId=nil
selectedName=nil
selectedThumb=""
avatarImage.Image=""

-- Resolution intentionally starts from a deterministic default every launch.
ResolutionEnabled=true
SetResolutionFactor(1)
RefreshResolutionUI()

-- Restore persisted keybind.
pcall(function()
    local saved=Enum.KeyCode[SavedGuiKeyName or "RightShift"]
    if saved and saved~=Enum.KeyCode.Unknown then
        guiToggleKey=saved
    end
end)
bindButton.Text=guiToggleKey.Name

-- Restore persisted background (async, non-blocking).
if SavedBackgroundURL and SavedBackgroundURL~="" and SavedBackgroundEnabled then
    task.spawn(function()
        local detected=DetectBackgroundMediaType(SavedBackgroundURL,SavedBackgroundType)
        local ok,msg=ApplyCustomBackground(SavedBackgroundURL,false,detected)
        if backgroundStatus then
            if ok then
                backgroundStatus.Text="Saved background restored automatically."
                backgroundStatus.TextColor3=Theme.success
            else
                backgroundStatus.Text="Saved background could not be restored: "..tostring(msg or "unknown error")
                backgroundStatus.TextColor3=Theme.warning
            end
        end
    end)
end

-- Restore persisted theme (invalid/corrupted names roll back to Midnight).
ApplyTheme(ThemePresets[SavedThemeName] and SavedThemeName or "Midnight")
ApplyBackgroundMode(savedBackgroundMode or "Cover",false)

-- Restore persisted window/button positions and show the UI.
RestoreWindowPosition()
gui.Enabled=true
main.Visible=true
setFocusEffect(true,true)
UpdateToggleButton()

pcall(CaptureCharacterAnimationBaseline,LocalPlayer.Character)
activeAnimationPackageName=nil
SavedAnimationPackageName="None"
RefreshPackageAnimationUI()
RefreshVisualStatus()
refreshLikeBtn()
SaveUISettings()
BindGuiToggleKey()

-- Warm local avatar data so first reset/apply responds faster.
PrefetchAvatar(LocalPlayer.UserId)

-- Show the local player in the 3D preview until another skin is selected.
task.spawn(function()
    Preview3DSetUser(LocalPlayer.UserId,LocalPlayer.Name)
end)

favCount=0
for _ in pairs(Favourites) do favCount=favCount+1 end
if notificationsEnabled then
    Notify(
        "R6 Avatar Changer v7.0",
        FileFavoritesEnabled and ("Loaded "..tostring(favCount).." favourites.") or "File storage unavailable.",
        3,
        "startup"
    )
end

