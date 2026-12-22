---
tags: [roblox, engine-reference, http]
---

# HttpService and JSON

Reference card for calling outside web APIs and for turning tables into JSON text and back. Web requests are **server only**; the JSON and GUID helpers work on both sides.

## What it's for
- Sending logs or reports to your own web server.
- Getting data from an outside API (a remote config, your own backend).
- Converting tables to strings (`JSONEncode`) and back (`JSONDecode`), for example to store a small table in an attribute or a StringValue.
- Making unique IDs with `GenerateGUID`.

## Key API

| Name | What it does |
|---|---|
| `HttpService:JSONEncode(table)` | Table -> JSON string. |
| `HttpService:JSONDecode(string)` | JSON string -> table. Errors on bad JSON. |
| `HttpService:GenerateGUID(wrapInCurlyBraces?)` | Random unique ID string. Pass `false` for no `{}`. |
| `HttpService:RequestAsync(options)` | Full request: `Url`, `Method`, `Headers`, `Body`. Returns `Success`, `StatusCode`, `StatusMessage`, `Headers`, `Body`. |
| `HttpService:GetAsync(url, nocache?, headers?)` | Simple GET. Returns the body string. |
| `HttpService:PostAsync(url, data, contentType?, compress?, headers?)` | Simple POST. Returns the body string. |
| `HttpService:UrlEncode(text)` | Makes text safe to put in a URL. |
| `HttpService:GetSecret(name)` | Gets a secret (like an API key) stored in your experience's settings. Returns a `Secret` object (not a readable string) that you pass in request headers. Server only. |
| `HttpService.HttpEnabled` | Must be on for web requests. Set in Game Settings > Security > Allow HTTP Requests. |

## Example: POST JSON to your own API
`Script` in `ServerScriptService`.

```lua
local HttpService = game:GetService("HttpService")

local API_URL = "https://example.com/api/report" -- your own server

local function sendReport(payload: { [string]: any }): boolean
	local ok, response = pcall(function()
		return HttpService:RequestAsync({
			Url = API_URL,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode(payload),
		})
	end)

	if not ok then
		warn("Request error: " .. tostring(response))
		return false
	end
	if not response.Success then
		warn("Server replied " .. response.StatusCode .. " " .. response.StatusMessage)
		return false
	end

	local decodedOk, data = pcall(function()
		return HttpService:JSONDecode(response.Body)
	end)
	if decodedOk then
		print("Reply:", data)
	end
	return true
end

sendReport({ event = "BossDefeated", serverId = game.JobId })
```

JSON on its own (works anywhere):

```lua
local HttpService = game:GetService("HttpService")

local settings = { music = true, volume = 0.5, keybinds = { "E", "Q" } }
local text = HttpService:JSONEncode(settings)
local back = HttpService:JSONDecode(text)
print(back.volume) --> 0.5
```

## Gotchas
- **Turn on HTTP Requests** in Game Settings > Security, or every request errors.
- **Requests are server only.** A LocalScript cannot call outside URLs. The client asks the server through a remote, and the server decides.
- **Always `pcall`.** Requests fail (timeouts, the other site is down, rate limits). `JSONDecode` errors on bad input too.
- **Check `response.Success`** with `RequestAsync`. A 404 or 500 reply doesn't throw an error; it just returns `Success = false`.
- **Never put API keys in scripts or replicated objects.** Store them as secrets in the experience settings and read them with `GetSecret` on the server.
- **Roblox web domains:** most `roblox.com` endpoints can't be called directly from game servers. Check the Creator Docs for which Roblox APIs are allowed.
- **JSON can't hold Roblox types.** `Vector3`, `CFrame`, `Color3`, Instances, and functions don't encode. Convert to plain numbers first (`{ x = v.X, y = v.Y, z = v.Z }`).
- **Mixed tables break.** Use arrays (`{1, 2, 3}`) or dictionaries with string keys. Arrays with holes (`nil` in the middle) can lose data.
- **Number keys become strings** when encoded as an object. `{[5] = "a", [10] = "b"}` comes back with keys `"5"` and `"10"`.
- **DataStores already handle tables.** You don't need to `JSONEncode` before `SetAsync`.
- **Don't send personal info** about players to outside servers, and follow Roblox's rules for external services.

## Limits
- There is a per-server limit on requests per minute: check the Creator Docs for current limits.

## Related
- [[DataStoreService]]
- [[Attributes]]
- [[Never Trust the Client]]
- [[Analytics Basics]]
