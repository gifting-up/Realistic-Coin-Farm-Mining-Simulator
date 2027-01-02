-- На сенсорном экране выбор цели и дистанция остаются у ProximityPromptService.
-- Один виджет заменяет стандартный значок. Удержание обрабатывает сам Prompt.
local TouchTarget={}
function TouchTarget.mount(gui,service,input,run,text,solid,ink,white,mint)
    service.MaxPromptsVisible=1
    local function prepare(obj)
        if obj:IsA("ProximityPrompt") then obj.Style=Enum.ProximityPromptStyle.Custom end
    end
    workspace.DescendantAdded:Connect(prepare)
    for _,obj in workspace:GetDescendants() do prepare(obj) end
    local button=text(gui,0,0,178,48,14,white,ink)
    button.Name="NearbyAction"
    button.AnchorPoint=Vector2.new(0.5,0.5)
    button.Visible=false
    local progress=solid(button,0,44,0,4,mint)
    local target,finger,elapsed
    local function release()
        if finger then
            finger=nil
            if target and target.Parent then target:InputHoldEnd() end
        end
        progress.Size=UDim2.fromOffset(0,4)
    end
    local function hide(p)
        if p~=target then return end
        release()
        target=nil
        button.Visible=false
    end
    service.PromptShown:Connect(function(p)
        if target then hide(target) end
        target=p
    end)
    service.PromptHidden:Connect(hide)
    button.InputBegan:Connect(function(t)
        if finger or not target or not button.Visible or not target.Enabled then return end
        if t.UserInputType==Enum.UserInputType.Touch or t.UserInputType==Enum.UserInputType.MouseButton1 then
            finger,elapsed=t,0
            target:InputHoldBegin()
        end
    end)
    input.InputEnded:Connect(function(t) if t==finger then release() end end)
    run.RenderStepped:Connect(function(dt)
        if not target then return end
        local node=target.Parent
        if not node or not target.Enabled or not service.Enabled then hide(target); return end
        local cam=workspace.CurrentCamera
        if not cam then hide(target); return end
        local pos=if node:IsA("Attachment") then node.WorldPosition else node.Position
        local at,visible=cam:WorldToScreenPoint(pos)
        if not visible then release(); button.Visible=false; return end
        if not finger then
            local size=gui.AbsoluteSize
            button.Position=UDim2.fromOffset(math.clamp(at.X,92,math.max(92,size.X-92)),
                math.clamp(at.Y-36,76,math.max(76,size.Y-108)))
        else
            elapsed+=dt
            progress.Size=UDim2.fromOffset(178*math.min(1,elapsed/math.max(0.01,target.HoldDuration)),4)
        end
        local caption=target.ActionText
        if target.ObjectText~="" then caption..="\n"..target.ObjectText end
        if button.Text~=caption then button.Text=caption end
        button.Visible=true
    end)
end
return TouchTarget
