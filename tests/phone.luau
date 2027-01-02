-- События касания без клавиатуры. Сигнал выбора цели эмулируется отдельно от LOS.
local service={Enabled=true,PromptShown=signal(),PromptHidden=signal()}
local input,run={InputEnded=signal()},{RenderStepped=signal()}
local active,shown=true,true
workspace.DescendantAdded=signal()
workspace.CurrentCamera.WorldToScreenPoint=function() return v(86,228,0),shown end
local function candidate(text,attachment)
    local p={ActionText=text,ObjectText="T1",Enabled=true,HoldDuration=0.4,
        Parent={IsA=function() return attachment end,Position=v(1,2,3),WorldPosition=v(4,5,6)},
        IsA=function(_,kind) return kind=="ProximityPrompt" end}
    function p:InputHoldBegin() assert(active); active=false end
    function p:InputHoldEnd() assert(not active); active=true end
    return p
end
local board=candidate("Сесть",true)
workspace.GetDescendants=function() return {board} end
local gui=Instance.new("ScreenGui")
local function button() return Instance.new("TextButton",gui) end
TouchTarget.mount(gui,service,input,run,button,function(b) return Instance.new("Frame",b) end)
local action=one("Name","NearbyAction")
assert(service.MaxPromptsVisible==1 and board.Style=="Custom" and not action.Visible)
local t={UserInputType="Touch"}
for _,id in {"door","doorHall","street","streetOutside","garage","garageOutside","kitchen","workshop","openBox","FarmOS","board"} do
    local p=if id=="board" then board else candidate(id,false)
    workspace.DescendantAdded.fire(p)
    service.PromptShown.fire(p)
    run.RenderStepped.fire(0.1)
    assert(p.Style=="Custom" and action.Visible and action.Text:find(p.ActionText))
    action.InputBegan.fire(t)
    action.InputBegan.fire(t)
    run.RenderStepped.fire(0.2)
    assert(not active and action:GetChildren()[1].Size[1]==89)
    input.InputEnded.fire(t)
    p.ActionText="Open"
    run.RenderStepped.fire(0.1)
    assert(active and action.Text=="Open\nT1")
    service.PromptHidden.fire(p)
    assert(not action.Visible)
end
service.PromptShown.fire(board)
run.RenderStepped.fire(0.1)
action.InputBegan.fire(t)
shown=false
run.RenderStepped.fire(0.1)
assert(active and not action.Visible)
shown=true
run.RenderStepped.fire(0.1)
assert(action.Visible)
service.Enabled=false
run.RenderStepped.fire(0.1)
assert(not action.Visible and #find("Name","NearbyAction")==1)
