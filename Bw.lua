-- RWL Wall Penetration
-- ServerScriptService

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FireEvent = ReplicatedStorage:FindFirstChild("RWL_Fire")

if not FireEvent then
	FireEvent = Instance.new("RemoteEvent")
	FireEvent.Name = "RWL_Fire"
	FireEvent.Parent = ReplicatedStorage
end

local MAX_RANGE = 500
local MAX_PENETRATIONS = 3
local BASE_DAMAGE = 35
local DAMAGE_MULTIPLIER = 0.65
local MAX_WALL_THICKNESS = 8

local function getHumanoid(part)
	local model = part and part:FindFirstAncestorOfClass("Model")
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function getExitPoint(part, hitPosition, direction)
	local localPos = part.CFrame:PointToObjectSpace(hitPosition)
	local half = part.Size / 2

	local dx = half.X - math.abs(localPos.X)
	local dy = half.Y - math.abs(localPos.Y)
	local dz = half.Z - math.abs(localPos.Z)

	local thickness = math.min(dx, dy, dz) * 2

	if thickness <= 0 or thickness > MAX_WALL_THICKNESS then
		return nil
	end

	return hitPosition + direction * thickness
end

FireEvent.OnServerEvent:Connect(function(player, origin, direction)

	if typeof(origin) ~= "Vector3"
		or typeof(direction) ~= "Vector3" then
		return
	end

	local character = player.Character

	if not character then
		return
	end

	direction = direction.Unit

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.IgnoreWater = true

	local currentOrigin = origin
	local damage = BASE_DAMAGE
	local penetrations = 0

	while damage > 1 do

		local result = workspace:Raycast(
			currentOrigin,
			direction * MAX_RANGE,
			params
		)

		if not result then
			break
		end

		local part = result.Instance
		local humanoid = getHumanoid(part)

		-- إصابة هدف
		if humanoid and humanoid.Health > 0 then
			humanoid:TakeDamage(damage)
			break
		end

		-- اختراق الجدار
		if part:IsA("BasePart")
			and part.CanCollide
			and penetrations < MAX_PENETRATIONS then

			local exitPoint = getExitPoint(
				part,
				result.Position,
				direction
			)

			if not exitPoint then
				break
			end

			penetrations += 1
			damage *= DAMAGE_MULTIPLIER

			currentOrigin =
				exitPoint + direction * 0.1

			table.insert(
				params.FilterDescendantsInstances,
				part
			)
		else
			break
		end
	end
end)
