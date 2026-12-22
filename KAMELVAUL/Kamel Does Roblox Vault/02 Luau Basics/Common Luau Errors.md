---
tags: [roblox, luau-basics, errors, debugging]
---

# Common Luau Errors

What the most common Output errors mean, what usually causes them in Roblox, and how to fix them.

## How to read an error

```
ServerScriptService.ShopServer:42: attempt to index nil with 'Value'
```

Script path, then line number, then the message. Fix the **first** red error first; many later errors are caused by it.

## Runtime errors

| Message (shortened) | Means | Usual fix |
|---|---|---|
| `attempt to index nil with 'X'` | You did `something.X` but `something` is nil | Find out why it's nil: misspelled name, not loaded yet, wrong path. Use `WaitForChild` on the client, or check `if something then` |
| `X is not a valid member of Y` | Y has no child or property called X (right now) | Check spelling and capitals; the object may not exist yet, so use `FindFirstChild` / `WaitForChild` |
| `attempt to call a nil value` | You called a function that doesn't exist | Misspelled function, a function defined below where it's used, or a module not returning it |
| `attempt to perform arithmetic (add) on nil and number` | Math with a nil | A stat or table field wasn't set; give it a default (`data.Coins or 0`) |
| `attempt to compare nil < number` | Comparing with a nil | Same as above |
| `attempt to concatenate nil with string` | `..` with a nil | Wrap with `tostring(x)` or check first; or use backtick strings |
| `invalid argument #1 to 'X' (number expected, got nil)` | Wrong type passed to a built-in | Check what you're passing; `tonumber` can return nil |
| `Unable to assign property X. string expected, got nil` | Setting a property to the wrong type | Make sure the value exists and is the right type |
| `Requested module experienced an error while loading` | A ModuleScript errored while being required | Look for the module's own error above this one |
| `Script timeout: exhausted allowed execution time` | A loop ran too long without yielding | Add `task.wait()` in long `while` loops; check for a loop that never ends |
| `Stack overflow` | A function calls itself forever | Fix the recursion; often a `.Changed` handler that changes the same value |

## Warnings that matter

Exact wording can change between Studio versions; the meaning stays the same.

| Warning | Means | Fix |
|---|---|---|
| `Infinite yield possible on 'Parent:WaitForChild("Name")'` | `WaitForChild` has waited a long time and the thing hasn't appeared | Wrong name, wrong parent, or it's in a place the client can't see (ServerStorage, ServerScriptService) |
| DataStore request was added to queue | Too many DataStore calls too fast | Save less often; don't save on every coin change |
| Studio access to API services is off | DataStores blocked in Studio | Game Settings > Security > Enable Studio Access to API Services |

## Syntax errors (code won't even run)

| Message | Usual cause |
|---|---|
| `Expected 'end' (to close 'function' at line N), got <eof>` | Missing `end` |
| `Expected identifier when parsing expression, got ')'` | Extra comma or a typo inside brackets |
| `Expected 'then' when parsing if statement` | Forgot `then`, or used `=` instead of `==` in the condition |
| `Incomplete statement: expected assignment or a function call` | A line that's just a value, like `x + 1` on its own |

Studio underlines these in red in the script editor. Check Script Analysis (View > Script Analysis) for a list.

## Roblox-specific causes

- **Using `LocalPlayer` on the server.** `Players.LocalPlayer` is nil in a Script, so `LocalPlayer.Name` gives "attempt to index nil".
- **Script in the wrong place.** A LocalScript in Workspace never runs. No error, just nothing. See [[Where Scripts Go]].
- **Client can't see server things.** `WaitForChild` on something in ServerStorage hangs forever on the client.
- **Character not loaded.** `player.Character.Humanoid` right after join is nil. Use `player.Character or player.CharacterAdded:Wait()`.
- **Name with spaces or dots.** `workspace.My Part` is invalid. Use `workspace["My Part"]`, or better, rename it without spaces.
- **Old API names.** `wait`, `spawn`, `:connect` still exist in some old code but are deprecated. Use `task.wait`, `task.spawn`, `:Connect`.
- **Leaderstats value vs object.** `coins = 5` replaces the variable; `coins.Value = 5` sets the stat.

## Asking Claude to fix an error

Give it:
1. The **full** error line and stack trace (copy from Output).
2. The one script the error names.
3. What you did right before it happened.

Template: [[Prompt - Fix a Bug]]. Process: [[The Fix-It Loop]].

## Prevent errors before they happen

- Use `WaitForChild` on the client for anything created in Studio.
- Use `FindFirstChild` plus an `if` when something might not exist.
- Give every data field a default value.
- Use tagged prints (`[Shop]`) so silent failures show up in Output.
- Turn on type checking for key modules. See [[Types in Luau]].

## Related
- [[The Fix-It Loop]]
- [[Prompt - Fix a Bug]]
- [[Where Scripts Go]]
- [[Types in Luau]]
- [[Luau Cheat Sheet]]
