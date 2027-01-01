--!strict
-- Дистанцию и сторону проёма проверяет владелец действия. Луч всегда строит сервер.
local Interaction={}

function Interaction.visible(player:Player, target:BasePart?, point:Vector3?):boolean
    local character=player.Character
    local head=character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
    if not character or not head then return false end
    local eye=(head :: BasePart).Position
    local goal=point or (target and target.Position)
    if not goal then return false end
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={character}
    local hit=workspace:Raycast(eye,goal-eye,params)
    return hit==nil or hit.Instance==target
end

return Interaction
