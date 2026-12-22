---
tags: [roblox, faq, ai-workflow, testing]
---
# FAQ - How Do I Let Claude See What It Built

How to give Claude "eyes" in Roblox Studio so it stops guessing.

## Short answer
Connect Claude to Studio with Roblox's official plugin ([[Free Guide - Connect AI to Roblox Studio]]). Once connected it can:
- take a screenshot of the Studio viewport,
- start and stop a playtest,
- read the Output window for errors,
- look through the Explorer to check what's actually in your place.

Then make "screenshot and check" part of every request.

## Prompts that use it
```
Build the shop counter. When you're done, take a screenshot,
compare it to the reference image I attached, and list what's different
before you say it's finished.
```
```
Start a playtest, walk to the shop, open it, then read the Output
and tell me every error or warning. Fix them, then test again.
```

## Browser tools are not Roblox tools
Browser testing skills (like Playwright skills) control a **web browser**. They're great for websites, but they can't see inside Roblox Studio. For Studio, use the Studio connection above.

## Without a Studio connection
- Take the screenshot yourself (Win+Shift+S on Windows, Cmd+Shift+4 on Mac) and paste it into the chat.
- Copy the red lines from the Output window and paste them in too.
- Say what you expected to happen and what happened instead.

## Make it a habit
- Ask for one piece at a time, with a screenshot after each.
- Make Claude list the differences before it says "done".
- Playtest on phone size too (Studio's device emulator).
- More testing steps: [[The Test Loop]].

## Related
- [[The Test Loop]]
- [[The Fix-It Loop]]
- [[Connect Claude to Roblox Studio]]
- [[FAQ - Why Do My AI Maps Look Bad]]
- [[FAQ Start Here]]
