--==================================================
-- VFX HAZE V10.5 (FIXED FOR BLOX FRUITS - LOW LAG)
-- GOLDEN BLACK COMPACT MOBILE EDITION
-- Features:
--   * Combine 2+ preset colors (SPLIT gradient/multi-part
--     or BLEND color mixing)
--   * Dedicated FPS Unlocker button (60 -> 120 -> MAX)
--   * Never changes character, Draco, NPC, or weapon colors
--   * Fast ClassName dispatch + 4s burst enforcement
--   * Safe UI host fallback (gethui -> CoreGui -> PlayerGui)
--==================================================
 
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
 
local Player = Players.LocalPlayer
if not Player then return end
 
local PlayerGui = Player:WaitForChild("PlayerGui", 15)
if not PlayerGui then return end
 
-- SAFE UI HOST
local guiParent = nil
pcall(function()
    if type(gethui) == "function" then
        local h = gethui()
        if h then guiParent = h end
    end
end)
 
local function canHostGui(parent)
    if not parent then return false end
    local ok = pcall(function()
        local probe = Instance.new("ScreenGui")
        probe.Name = "__haze_probe"
        probe.Parent = parent
        probe:Destroy()
    end)
    return ok
end
 
if not canHostGui(guiParent) then
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and canHostGui(core) then
        guiParent = core
    else
        guiParent = PlayerGui
    end
end
 
-- CLEAN OLD GUI
pcall(function()
    for _, host in ipairs({guiParent, PlayerGui}) do
        local old = host:FindFirstChild("HazeVFXChangerV10")
        if old then old:Destroy() end
    end
end)
 
-- THEME
local T = {
    bg = Color3.fromRGB(9,10,14),
    panel = Color3.fromRGB(23,27,36),
    button = Color3.fromRGB(39,44,56),
    red = Color3.fromRGB(155,20,42),
    darkRed = Color3.fromRGB(75,9,24),
    gold = Color3.fromRGB(220,225,235),
    white = Color3.fromRGB(235,238,245),
    green = Color3.fromRGB(65,220,130)
}
 
local GOLD = Color3.fromRGB(255,190,45)
local BLACK = Color3.fromRGB(10,10,10)
 
-- PRESETS
local presets = {
    {"Blood Moon",Color3.fromRGB(160,0,32)},
    {"Inferno",Color3.fromRGB(255,59,22)},
    {"Royal Purple",Color3.fromRGB(121,43,206)},
    {"Phantom Blue",Color3.fromRGB(22,75,206)},
    {"Toxic Green",Color3.fromRGB(32,200,120)},
    {"Cyber Cyan",Color3.fromRGB(0,207,232)},
    {"Rose Gold",Color3.fromRGB(199,123,112)},
    {"Obsidian",Color3.fromRGB(35,37,48)},
    {"Solar Gold",Color3.fromRGB(229,173,40)},
    {"Arctic White",Color3.fromRGB(232,243,255)},
    {"Void Violet",Color3.fromRGB(64,0,95)},
    {"Emerald",Color3.fromRGB(0,132,90)}
}
 
-- STATE (supports combining 1 or more presets)
local selectedIndices = {1}
local selectedSet = {[1] = true}
local comboMode = false
local mixStyle = "SPLIT" -- "SPLIT" (gradient + alternating) or "BLEND" (averaged RGB)
 
local paletteColors = {presets[1][2]}
local paletteCount = 1
local blendedColor = presets[1][2]
local desiredSeq = ColorSequence.new(presets[1][2])
local selectedLabelText = string.upper(presets[1][1])
 
local enabled = true
local locked = false
local openLocked = false
 
local function rebuildPalette()
    local cols = {}
    local names = {}
    local rSum, gSum, bSum = 0, 0, 0
 
    for _, idx in ipairs(selectedIndices) do
        local p = presets[idx]
        if p then
            local c = p[2]
            cols[#cols + 1] = c
            names[#names + 1] = string.upper(p[1])
            rSum += c.R
            gSum += c.G
            bSum += c.B
        end
    end
 
    if #cols == 0 then
        cols[1] = presets[1][2]
        names[1] = string.upper(presets[1][1])
        rSum, gSum, bSum = cols[1].R, cols[1].G, cols[1].B
    end
 
    local n = #cols
    paletteColors = cols
    paletteCount = n
    blendedColor = Color3.new(rSum / n, gSum / n, bSum / n)
    selectedLabelText = table.concat(names, " + ")
 
    if n == 1 then
        desiredSeq = ColorSequence.new(cols[1])
    elseif mixStyle == "BLEND" then
        desiredSeq = ColorSequence.new(blendedColor)
    else
        local keypoints = {}
        for i = 1, n do
            keypoints[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), cols[i])
        end
        desiredSeq = ColorSequence.new(keypoints)
    end
end
 
-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "HazeVFXChangerV10"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10000000
gui.Parent = guiParent
 
local function make(class,parent,props)
    local obj = Instance.new(class)
    for k,v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end
 
local function round(obj,r)
    make("UICorner",obj,{
        CornerRadius = UDim.new(0,r or 8)
    })
end
 
local function outline(obj,color)
    make("UIStroke",obj,{
        Color = color or T.gold,
        Thickness = 1.2,
        Transparency = 0.08
    })
end
 
local function button(parent,text,pos,size,color)
    local b = make("TextButton",parent,{
        Position = pos,
        Size = size,
        BackgroundColor3 = color or T.button,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = T.white,
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true
    })
    round(b,6)
    return b
end
 
--==================================================
-- MAIN MENU
--==================================================
 
local main = make("Frame",gui,{
    Size = UDim2.fromOffset(205,328),
    Position = UDim2.new(0.5,-102.5,0.5,-164),
    BackgroundColor3 = T.bg,
    BorderSizePixel = 0,
    Active = true
})
 
round(main,10)
outline(main,Color3.fromRGB(145,155,175))
 
-- HEADER
local header = make("Frame",main,{
    Size = UDim2.new(1,0,0,30),
    BackgroundColor3 = T.darkRed,
    BorderSizePixel = 0,
    Active = true
})
 
round(header,9)
 
make("TextLabel",header,{
    Position = UDim2.fromOffset(9,0),
    Size = UDim2.new(1,-42,1,0),
    BackgroundTransparency = 1,
    Text = "VFX HAZE V10.5",
    TextColor3 = T.white,
    TextSize = 11,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left
})
 
local close = button(
    header,
    "X",
    UDim2.new(1,-27,0,4),
    UDim2.fromOffset(22,22),
    T.button
)
 
-- STATUS
local status = make("TextLabel",main,{
    Position = UDim2.fromOffset(9,33),
    Size = UDim2.new(1,-18,0,14),
    BackgroundTransparency = 1,
    Text = "STATUS: ON",
    TextColor3 = T.green,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
})
 
local selected = make("TextLabel",main,{
    Position = UDim2.fromOffset(9,48),
    Size = UDim2.new(1,-18,0,14),
    BackgroundTransparency = 1,
    Text = "SELECTED: BLOOD MOON",
    TextColor3 = blendedColor,
    TextSize = 8,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd
})
 
local function updateStatus()
    status.Text = enabled and "STATUS: ON" or "STATUS: OFF"
    status.TextColor3 = enabled and T.green
        or Color3.fromRGB(255,70,70)
end
 
local function updateSelected()
    selected.Text = "SELECTED: "..selectedLabelText
    selected.TextColor3 = blendedColor
end
 
--==================================================
-- FAST VFX ENGINE
--==================================================
 
local KIND_MAP = {
    ParticleEmitter = 1,
    Beam = 1,
    Trail = 1,
    MeshPart = 2,
    Part = 2,
    WedgePart = 2,
    CornerWedgePart = 2,
    TrussPart = 2,
    UnionOperation = 2,
    Decal = 3,
    Texture = 3,
    SpecialMesh = 4,
    SurfaceAppearance = 5,
    ImageLabel = 6,
    ImageButton = 6,
    Fire = 7,
    Smoke = 8,
    Sparkles = 9,
    PointLight = 10,
    SpotLight = 10,
    SurfaceLight = 10,
    Highlight = 11
}
 
local IS_PURE_VFX_KIND = {
    [1] = true,
    [7] = true,
    [8] = true,
    [9] = true,
    [10] = true
}
 
local originals = setmetatable({}, {__mode="k"})
 
local function remember(obj,prop)
    local t = originals[obj]
    if not t then
        t = {}
        originals[obj] = t
    end
 
    if t[prop] == nil then
        local ok,value = pcall(function()
            return obj[prop]
        end)
        if ok then
            t[prop] = value
        end
    end
end
 
local function change(obj,prop,value)
    remember(obj,prop)
    pcall(function()
        obj[prop] = value
    end)
end
 
local function restore()
    for obj,props in pairs(originals) do
        if obj and obj.Parent then
            for prop,value in pairs(props) do
                pcall(function()
                    obj[prop] = value
                end)
            end
        end
    end
end
 
local blockedMapWords = {
    "map","locations","terrain","environment",
    "scenery","foliage","building","buildings","decor"
}
 
local charExactNames = {
    characters = true,
    npcs = true,
    enemies = true
}
 
local effectContainerNames = {
    _worldorigin = true,
    effects = true,
    vfx = true,
    fx = true,
    debris = true,
    projectiles = true
}
 
local portalKeywords = {
    "portal","portalx","rift","worldwarp",
    "dimensional","quantum","warp","teleport","gate"
}
 
local effectKeywords = {
    "effect","vfx","fx","slash","aura","skill","ability",
    "projectile","explosion","shockwave","blast","orb",
    "ring","wave","burst","hit","trail","beam","flame"
}
 
local uiIgnoreWords = {
    "health","name","title","bounty","level","tag","overhead","hp"
}
 
local function nameHasWord(name, words)
    local lower = string.lower(name)
    local compact = string.gsub(lower,"[%s_%-]","")
    for _,w in ipairs(words) do
        if string.find(lower,w,1,true)
        or string.find(compact,w,1,true) then
            return true
        end
    end
    return false
end
 
local effectRoots = setmetatable({}, {__mode="k"})
local scannedRoots = setmetatable({}, {__mode="k"})
local charModelMemo = setmetatable({}, {__mode="k"})
 
local function isCharacterModel(inst)
    local m = charModelMemo[inst]
    if m ~= nil then return m end
    local res = inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") ~= nil
    charModelMemo[inst] = res
    return res
end
 
local function inspectAncestors(obj)
    local mapBlocked = false
    local inEffectBox = false
    local rootMarked = false
    local isPortal = nameHasWord(obj.Name, portalKeywords)
    local firstRoot = nil
 
    local cur = obj.Parent
    for _ = 1, 9 do
        if not cur or cur == Workspace then break end
 
        local class = cur.ClassName
        if class == "Tool" or class == "Accessory" or class == "Hat" then
            return true, true, false, false, false, nil
        end
 
        local lower = string.lower(cur.Name)
        if charExactNames[lower] or isCharacterModel(cur) then
            return true, true, false, false, false, nil
        end
 
        if effectContainerNames[lower] then
            inEffectBox = true
        elseif not firstRoot and (class == "Model" or class == "Folder" or cur:IsA("BasePart")) then
            firstRoot = cur
        end
 
        if effectRoots[cur] then
            rootMarked = true
        end
 
        if not mapBlocked and nameHasWord(cur.Name, blockedMapWords) then
            mapBlocked = true
        end
 
        if not isPortal and nameHasWord(cur.Name, portalKeywords) then
            isPortal = true
        end
 
        cur = cur.Parent
    end
 
    return false, mapBlocked, inEffectBox, rootMarked, isPortal, firstRoot
end
 
local function supported(obj, kind, fromSpawn)
    local charProtected, mapBlocked, inEffectBox, rootMarked, isPortal, firstRoot = inspectAncestors(obj)
 
    if charProtected then
        return false, nil
    end
 
    if IS_PURE_VFX_KIND[kind] then
        local rootToScan = nil
        if not mapBlocked and firstRoot and not effectRoots[firstRoot] then
            effectRoots[firstRoot] = true
            rootToScan = firstRoot
        end
        return true, rootToScan
    end
 
    if kind == 11 then
        return (not mapBlocked) or isPortal, nil
    end
 
    if kind == 2 then
        if isPortal then return true, nil end
        if mapBlocked then return false, nil end
        if obj.CanCollide then return false, nil end
        if rootMarked or nameHasWord(obj.Name, effectKeywords) then
            return true, nil
        end
        if obj.Material == Enum.Material.Neon
        or obj.Material == Enum.Material.ForceField then
            return true, nil
        end
        if fromSpawn and inEffectBox then
            return true, nil
        end
        return false, nil
    end
 
    if kind == 3 or kind == 4 or kind == 5 then
        if isPortal then return true, nil end
        if mapBlocked then return false, nil end
        local parent = obj.Parent
        if parent and parent:IsA("BasePart") and not parent.CanCollide then
            if rootMarked
            or nameHasWord(parent.Name, effectKeywords)
            or parent.Material == Enum.Material.Neon
            or parent.Material == Enum.Material.ForceField
            or (fromSpawn and inEffectBox) then
                return true, nil
            end
        end
        return false, nil
    end
 
    if kind == 6 then
        if mapBlocked then return false, nil end
        local guiAncestor = obj:FindFirstAncestorWhichIsA("BillboardGui")
            or obj:FindFirstAncestorWhichIsA("SurfaceGui")
        if not guiAncestor then return false, nil end
        if nameHasWord(guiAncestor.Name, uiIgnoreWords) then return false, nil end
        return (rootMarked or (fromSpawn and inEffectBox)), nil
    end
 
    return false, nil
end
 
local function getColorsForSlot(slot)
    if paletteCount == 1 then
        local c = paletteColors[1]
        return c, c
    end
    if mixStyle == "BLEND" then
        return blendedColor, blendedColor
    end
    local idx1 = ((slot - 1) % paletteCount) + 1
    local idx2 = (slot % paletteCount) + 1
    return paletteColors[idx1], paletteColors[idx2]
end
 
local function recolorKind(obj, kind, slot)
    if kind == 1 then
        if obj.Color ~= desiredSeq then
            change(obj,"Color",desiredSeq)
        end
        return
    end
 
    local c, c2 = getColorsForSlot(slot)
 
    if kind == 2 then
        if obj.Color ~= c then
            change(obj,"Color",c)
        end
    elseif kind == 3 then
        if obj.Color3 ~= c then
            change(obj,"Color3",c)
        end
    elseif kind == 4 then
        local target = (obj.TextureId ~= "")
            and Vector3.new(c.R, c.G, c.B)
            or Vector3.new(1, 1, 1)
        if obj.VertexColor ~= target then
            change(obj,"VertexColor",target)
        end
    elseif kind == 5 then
        pcall(function()
            if obj.Color ~= c then
                change(obj,"Color",c)
            end
        end)
    elseif kind == 6 then
        if obj.ImageColor3 ~= c then
            change(obj,"ImageColor3",c)
        end
    elseif kind == 7 then
        if obj.Color ~= c then
            change(obj,"Color",c)
        end
        if obj.SecondaryColor ~= c2 then
            change(obj,"SecondaryColor",c2)
        end
    elseif kind == 8 then
        if obj.Color ~= c then
            change(obj,"Color",c)
        end
    elseif kind == 9 then
        if obj.SparkleColor ~= c then
            change(obj,"SparkleColor",c)
        end
    elseif kind == 10 then
        if obj.Color ~= c then
            change(obj,"Color",c)
        end
    elseif kind == 11 then
        if obj.FillColor ~= c then
            change(obj,"FillColor",c)
        end
        if obj.OutlineColor ~= c2 then
            change(obj,"OutlineColor",c2)
        end
    end
end
 
-- TRACKING
local trackedObjs = {}
local trackedKinds = {}
local trackedSlots = {}
local trackedSet = setmetatable({}, {__mode="k"})
local trackedN = 0
 
local pendingObjs = {}
local pendingKinds = {}
local pendingSlots = {}
local pendingN = 0
 
local activeObjs = {}
local activeKinds = {}
local activeSlots = {}
local activeUntil = {}
local activeN = 0
local MAX_ACTIVE = 220
 
local slotCounter = 0
 
local function pushPending(obj, kind, slot)
    pendingN += 1
    pendingObjs[pendingN] = obj
    pendingKinds[pendingN] = kind
    pendingSlots[pendingN] = slot
end
 
local function enqueue(obj, fromSpawn)
    if not enabled or trackedSet[obj] then return end
 
    local kind = KIND_MAP[obj.ClassName]
    if not kind then return end
 
    local ok, rootToScan = supported(obj, kind, fromSpawn)
 
    if rootToScan and not scannedRoots[rootToScan] then
        scannedRoots[rootToScan] = true
        task.spawn(function()
            local listOk, list = pcall(function() return rootToScan:GetDescendants() end)
            if not listOk or not list then return end
            for i = 1, #list do
                if not enabled then return end
                enqueue(list[i], fromSpawn)
                if i % 150 == 0 then task.wait() end
            end
        end)
    end
 
    if not ok then return end
 
    slotCounter += 1
    local slot = slotCounter
 
    trackedSet[obj] = true
    trackedN += 1
    trackedObjs[trackedN] = obj
    trackedKinds[trackedN] = kind
    trackedSlots[trackedN] = slot
 
    if fromSpawn then
        recolorKind(obj, kind, slot)
        if activeN < MAX_ACTIVE then
            activeN += 1
            activeObjs[activeN] = obj
            activeKinds[activeN] = kind
            activeSlots[activeN] = slot
            activeUntil[activeN] = os.clock() + 4
        end
    else
        pushPending(obj, kind, slot)
    end
end
 
local scanDone = false
local scanRunning = false
 
local function scanOnce()
    if not enabled or scanDone or scanRunning then return end
    scanRunning = true
 
    task.spawn(function()
        local ok, list = pcall(function() return Workspace:GetDescendants() end)
        if not ok or not list then
            scanRunning = false
            return
        end
 
        for i = 1, #list do
            if not enabled then break end
            enqueue(list[i], false)
            if i % 350 == 0 then task.wait() end
        end
 
        scanDone = true
        scanRunning = false
    end)
end
 
local function apply()
    if not enabled then return end
 
    pendingObjs = {}
    pendingKinds = {}
    pendingSlots = {}
    pendingN = 0
 
    for i = 1, trackedN do
        local obj = trackedObjs[i]
        if obj and obj.Parent then
            pushPending(obj, trackedKinds[i], trackedSlots[i])
        end
    end
 
    if not scanDone then
        scanOnce()
    end
end
 
Workspace.DescendantAdded:Connect(function(obj)
    if enabled then
        enqueue(obj, true)
    end
end)
 
local enforceClock = 0
local compactClock = 0
 
RunService.Heartbeat:Connect(function(dt)
    if not enabled then return end
 
    local count = 0
    while pendingN > 0 and count < 90 do
        local obj = pendingObjs[pendingN]
        local kind = pendingKinds[pendingN]
        local slot = pendingSlots[pendingN]
        pendingObjs[pendingN] = nil
        pendingKinds[pendingN] = nil
        pendingSlots[pendingN] = nil
        pendingN -= 1
 
        if obj and obj.Parent then
            recolorKind(obj, kind, slot)
        end
        count += 1
    end
 
    enforceClock += dt
    if activeN > 0 and enforceClock >= 0.065 then
        enforceClock = 0
        local now = os.clock()
        local i = 1
        while i <= activeN do
            local obj = activeObjs[i]
            if obj and obj.Parent and now < activeUntil[i] then
                recolorKind(obj, activeKinds[i], activeSlots[i])
                i += 1
            else
                activeObjs[i] = activeObjs[activeN]
                activeKinds[i] = activeKinds[activeN]
                activeSlots[i] = activeSlots[activeN]
                activeUntil[i] = activeUntil[activeN]
                activeObjs[activeN] = nil
                activeKinds[activeN] = nil
                activeSlots[activeN] = nil
               activeUntil[activeN] = nil
                activeN -= 1
            end
        end
    end
 
    compactClock += dt
    if compactClock >= 10 then
        compactClock = 0
        local freshObjs, freshKinds, freshSlots = {}, {}, {}
        local n = 0
        for i = 1, trackedN do
            local obj = trackedObjs[i]
            if obj and obj.Parent then
                n += 1
                freshObjs[n] = obj
                freshKinds[n] = trackedKinds[i]
                freshSlots[n] = trackedSlots[i]
            else
                trackedSet[obj] = nil
            end
        end
        trackedObjs = freshObjs
        trackedKinds = freshKinds
        trackedSlots = freshSlots
        trackedN = n
    end
end)
 
--==================================================
-- ENABLE / DISABLE
--==================================================
 
local toggle = button(
    main,
    "ENABLE / DISABLE",
    UDim2.fromOffset(9,66),
    UDim2.new(1,-18,0,24),
    T.red
)
 
toggle.Activated:Connect(function()
    enabled = not enabled
 
    if enabled then
        apply()
    else
        pendingObjs = {}
        pendingKinds = {}
        pendingSlots = {}
        pendingN = 0
        activeObjs = {}
        activeKinds = {}
        activeSlots = {}
        activeUntil = {}
        activeN = 0
        restore()
    end
 
    updateStatus()
end)
 
--==================================================
-- COLOUR SECTION
--==================================================
 
make("TextLabel",main,{
    Position = UDim2.fromOffset(9,94),
    Size = UDim2.new(1,-18,0,15),
    BackgroundTransparency = 1,
    Text = "✦ CHANGE COLOUR",
    TextColor3 = T.white,
    TextSize = 10,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
})
 
local list = make("ScrollingFrame",main,{
    Position = UDim2.fromOffset(9,112),
    Size = UDim2.new(1,-18,0,124),
    BackgroundColor3 = T.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Color3.fromRGB(160,170,190),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new()
})
 
round(list,7)
 
make("UIPadding",list,{
    PaddingTop = UDim.new(0,5),
    PaddingLeft = UDim.new(0,5),
    PaddingRight = UDim.new(0,5),
    PaddingBottom = UDim.new(0,5)
})
 
make("UIGridLayout",list,{
    CellSize = UDim2.new(0.5,-4,0,22),
    CellPadding = UDim2.fromOffset(4,4),
    SortOrder = Enum.SortOrder.LayoutOrder
})
 
local presetButtons = {}
 
local function refreshPresetHighlights()
    for idx, b in ipairs(presetButtons) do
        b.BackgroundColor3 = selectedSet[idx] and T.darkRed or T.button
    end
end
 
for i,data in ipairs(presets) do
    local name = data[1]
 
    local b = button(
        list,
        name,
        UDim2.new(),
        UDim2.fromOffset(90,22),
        T.button
    )
 
    b.LayoutOrder = i
    b.TextSize = 8
    presetButtons[i] = b
 
    b.Activated:Connect(function()
        if comboMode then
            if selectedSet[i] then
                if #selectedIndices > 1 then
                    selectedSet[i] = nil
                    for k, v in ipairs(selectedIndices) do
                        if v == i then
                            table.remove(selectedIndices, k)
                            break
                        end
                    end
                end
            else
                selectedSet[i] = true
                selectedIndices[#selectedIndices + 1] = i
            end
        else
            selectedIndices = {i}
            selectedSet = {[i] = true}
        end
 
        rebuildPalette()
        updateSelected()
        refreshPresetHighlights()
        apply()
    end)
end
 
refreshPresetHighlights()
 
--==================================================
-- COMBINE COLORS ROW
--==================================================
 
local comboBtn = button(
    main,
    "COMBO: OFF",
    UDim2.fromOffset(9,242),
    UDim2.fromOffset(91,22),
    T.button
)
 
comboBtn.Activated:Connect(function()
    comboMode = not comboMode
    comboBtn.Text = comboMode and "COMBO: ON" or "COMBO: OFF"
    comboBtn.TextColor3 = comboMode and T.green or T.white
 
    if not comboMode and #selectedIndices > 1 then
        local keep = selectedIndices[1]
        selectedIndices = {keep}
        selectedSet = {[keep] = true}
        rebuildPalette()
        updateSelected()
        refreshPresetHighlights()
        apply()
    end
end)
 
local mixStyleBtn = button(
    main,
    "STYLE: SPLIT",
    UDim2.fromOffset(105,242),
    UDim2.fromOffset(91,22),
    T.button
)
mixStyleBtn.TextColor3 = GOLD
 
mixStyleBtn.Activated:Connect(function()
    mixStyle = (mixStyle == "SPLIT") and "BLEND" or "SPLIT"
    mixStyleBtn.Text = "STYLE: "..mixStyle
    rebuildPalette()
    updateSelected()
    apply()
end)
 
--==================================================
-- FPS UNLOCKER ROW
--==================================================
 
local fpsModes = {
    {label = "FPS UNLOCK: 60",  cap = 60,  color = T.white},
    {label = "FPS UNLOCK: 120", cap = 120, color = T.green},
    {label = "FPS UNLOCK: MAX", cap = 999, color = GOLD}
}
local fpsIndex = 1
 
local function getFpsSetter()
    if type(setfpscap) == "function" then return setfpscap end
    if type(set_fps_cap) == "function" then return set_fps_cap end
    return nil
end
 
local fpsBtn = button(
    main,
    "FPS UNLOCK: 60",
    UDim2.fromOffset(9,270),
    UDim2.new(1,-18,0,22),
    T.button
)
 
local function applyFpsMode(idx)
    fpsIndex = idx
    local m = fpsModes[fpsIndex]
    local setter = getFpsSetter()
    if setter then
        pcall(setter, m.cap)
        fpsBtn.Text = m.label
        fpsBtn.TextColor3 = m.color
    else
        fpsBtn.Text = "FPS UNLOCK: N/A"
        fpsBtn.TextColor3 = Color3.fromRGB(255,110,110)
    end
end
 
fpsBtn.Activated:Connect(function()
    local nextIdx = (fpsIndex % #fpsModes) + 1
    applyFpsMode(nextIdx)
end)
 
--==================================================
-- LOCK CONTROLS
--==================================================
 
local lock = button(
    main,
    "MAIN: OFF",
    UDim2.fromOffset(9,298),
    UDim2.fromOffset(58,22),
    T.button
)
 
lock.TextColor3 = T.white
 
lock.Activated:Connect(function()
    locked = not locked
    lock.Text = locked and "MAIN: ON" or "MAIN: OFF"
    lock.TextColor3 = locked and T.green or T.white
end)
 
local openLock = button(
    main,
    "OPEN: OFF",
    UDim2.fromOffset(73,298),
    UDim2.fromOffset(58,22),
    T.button
)
 
openLock.TextColor3 = GOLD
 
openLock.Activated:Connect(function()
    openLocked = not openLocked
    openLock.Text = openLocked and "OPEN: ON" or "OPEN: OFF"
    openLock.TextColor3 = openLocked and T.green or GOLD
end)
 
-- RESET
local reset = button(
    main,
    "RESET",
    UDim2.fromOffset(137,298),
    UDim2.fromOffset(59,22),
    T.darkRed
)
 
--==================================================
-- GOLDEN BLACK OPEN BUTTON
--==================================================
 
local open = button(
    gui,
    "VFX HAZE",
    UDim2.new(0,10,0.75,0),
    UDim2.fromOffset(100,29),
    BLACK
)
 
open.BackgroundColor3 = BLACK
open.TextColor3 = GOLD
open.TextSize = 10
open.Active = true
 
outline(open,GOLD)
 
--==================================================
-- OPEN BUTTON DRAG
--==================================================
 
local openPress = nil
local openDragging = false
local openDragStart = nil
local openStartPosition = nil
local openWasDragged = false
 
local DRAG_THRESHOLD = 11
local DRAG_SENSITIVITY = 0.55
 
open.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
 
        openPress = input
        openDragging = false
        openWasDragged = false
        openDragStart = input.Position
        openStartPosition = open.AbsolutePosition
    end
end)
 
--==================================================
-- MAIN MENU DRAG
--==================================================
 
local mainDragging = false
local mainDragInput = nil
local mainDragStart = nil
local mainStartPosition = nil
 
header.InputBegan:Connect(function(input)
    if locked then return end
 
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
 
        mainDragging = true
        mainDragStart = input.Position
        mainStartPosition = main.AbsolutePosition
 
        if input.UserInputType == Enum.UserInputType.Touch then
            mainDragInput = input
        end
    end
end)
 
-- DRAG UPDATES
UIS.InputChanged:Connect(function(input)
    local mouseMove =
        input.UserInputType == Enum.UserInputType.MouseMovement
 
    local camera = Workspace.CurrentCamera
    if not camera then return end
 
    local viewport = camera.ViewportSize
 
    -- MAIN MENU
    if mainDragging and not locked then
        if mouseMove or input == mainDragInput then
            local delta = input.Position - mainDragStart
 
            local x = math.clamp(
                mainStartPosition.X + delta.X,
                0,
                math.max(0,viewport.X-main.AbsoluteSize.X)
            )
 
            local y = math.clamp(
                mainStartPosition.Y + delta.Y,
                0,
                math.max(0,viewport.Y-main.AbsoluteSize.Y)
            )
 
            main.Position = UDim2.fromOffset(x,y)
        end
    end
 
    -- OPEN BUTTON
    if openPress then
        if mouseMove or input == openPress then
            local delta = input.Position - openDragStart
 
            if not openLocked then
                if math.abs(delta.X) > DRAG_THRESHOLD
                or math.abs(delta.Y) > DRAG_THRESHOLD then
                    openDragging = true
                    openWasDragged = true
                end
            end
 
            if openDragging and not openLocked then
                local slowDelta = delta * DRAG_SENSITIVITY
 
                local x = math.clamp(
                    openStartPosition.X + slowDelta.X,
                    0,
                    math.max(0,viewport.X-open.AbsoluteSize.X)
                )
 
                local y = math.clamp(
                    openStartPosition.Y + slowDelta.Y,
                    0,
                    math.max(0,viewport.Y-open.AbsoluteSize.Y)
                )
 
                open.Position = UDim2.fromOffset(x,y)
            end
        end
    end
end)
 
--==================================================
-- INPUT END
--==================================================
 
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
 
        mainDragging = false
        mainDragInput = nil
 
        if openPress and (
            input == openPress
            or input.UserInputType == Enum.UserInputType.MouseButton1
        ) then
            if not openWasDragged then
                main.Visible = not main.Visible
            end
 
            openPress = nil
            openDragging = false
            openWasDragged = false
        end
    end
end)
 
-- CLOSE
close.Activated:Connect(function()
    main.Visible = false
end)
 
--==================================================
-- RESET POSITIONS AND SETTINGS
--==================================================
 
reset.Activated:Connect(function()
    selectedIndices = {1}
    selectedSet = {[1] = true}
    comboMode = false
    mixStyle = "SPLIT"
    rebuildPalette()
 
    enabled = true
    locked = false
    openLocked = false
 
    main.Position = UDim2.new(0.5,-102.5,0.5,-164)
    open.Position = UDim2.new(0,10,0.75,0)
 
    comboBtn.Text = "COMBO: OFF"
    comboBtn.TextColor3 = T.white
 
    mixStyleBtn.Text = "STYLE: SPLIT"
    mixStyleBtn.TextColor3 = GOLD
 
    applyFpsMode(1)
 
    lock.Text = "MAIN: OFF"
    lock.TextColor3 = T.white
 
    openLock.Text = "OPEN: OFF"
    openLock.TextColor3 = GOLD
 
    refreshPresetHighlights()
    updateStatus()
    updateSelected()
    restore()
    apply()
end)
 
-- START
updateStatus()
updateSelected()
scanOnce()
 
print("VFX HAZE V10.5 LOADED")
