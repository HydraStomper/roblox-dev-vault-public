---
type: note
tags: [scripting, code]
status: draft
---

# Module Pattern

```lua
--!strict
local Inventory = {}
Inventory.__index = Inventory

export type Inventory = typeof(setmetatable({} :: {
	items: {[string]: number},
}, Inventory))

function Inventory.new(): Inventory
	return setmetatable({ items = {} }, Inventory)
end

function Inventory.add(self: Inventory, id: string, amount: number)
	self.items[id] = (self.items[id] or 0) + amount
end

return Inventory
```

Related: [[Scripting]], [[Luau Snippets]]
