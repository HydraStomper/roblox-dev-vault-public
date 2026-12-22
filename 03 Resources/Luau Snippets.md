---
type: resource
tags: [resource, code]
status: active
---

# Luau Snippets

Small patterns. For full tested modules see [[Script Module Library]], [[Data Service Module]], [[Purchase Handling]], [[Sound Library]], [[VFX Library]].

## Retry with backoff (full version: DataService `_retry`)
```lua
local function retry(fn: () -> any, attempts: number?): (boolean, any)
	local tries = attempts or 3
	local last: any
	for i = 1, tries do
		local ok, result = pcall(fn)
		if ok then return true, result end
		last = result
		if i < tries then task.wait(2 ^ (i - 1)) end
	end
	return false, last
end
```

## Validate a remote
Use `RemoteGuard.Bind` (type checks, rate limit, pcall) instead of a bare `OnServerEvent`:
```lua
RemoteGuard.Bind(Remotes.Get("BuyItem"), {
	minInterval = 0.3,
	validate = function(player, itemId) return RemoteGuard.IsString(itemId, 32) and ItemConfig[itemId] ~= nil end,
	handler = function(player, itemId) Shop.TryBuy(player, itemId) end,
})
```

## Cleanup
```lua
local maid = Maid.new()
maid:Give(part.Touched:Connect(onTouched))
maid:Give(task.delay(5, fn))   -- threads are cancelled on Clean
maid:Clean()
```

## Tween with overshoot
```lua
TweenService:Create(obj, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = target }):Play()
```

## Format big numbers
```lua
local SUFFIXES = { "", "K", "M", "B", "T" }
local function short(n: number): string
	local i = 1
	while n >= 1000 and i < #SUFFIXES do n /= 1000 i += 1 end
	return (if i == 1 then tostring(math.floor(n)) else string.format("%.1f", n)) .. SUFFIXES[i]
end
```

## Wait for a character safely
```lua
local char = player.Character or player.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart", 10)
```

## Tag-based lookup (instead of scanning workspace)
```lua
for _, inst in CollectionService:GetTagged("Collectible") do setup(inst) end
CollectionService:GetInstanceAddedSignal("Collectible"):Connect(setup)
```
These snippets are patterns; only the library modules they reference were tested.

Related: [[Scripting]], [[Networking and Security]]
