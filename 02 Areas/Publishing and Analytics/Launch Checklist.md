---
type: note
tags: [publishing, checklist]
status: active
---

# Launch Checklist

## Before publishing
- [ ] [[Game Quality Checklist]] passed (gameplay, UI on phone/tablet/PC, code, performance).
- [ ] Fresh-account test on a phone: tutorial, first reward, first upgrade, shop, rejoin keeps progress ([[Onboarding and Tutorials]], [[Data and Saving]]).
- [ ] 6 year old test on every screen ([[Kids Audience Rules]]).
- [ ] No console errors or warnings at spawn and during a 10 minute session.
- [ ] Sounds audition and SoundCheck run ([[Sound Library]]).
- [ ] Purchases tested: grant once, restore on rejoin, no unprompted popups ([[Purchase Handling]]).
- [ ] Remotes validated, no exploitable currency paths ([[Networking and Security]]).
- [ ] Performance checked on a low-end phone ([[Performance]]).
- [ ] Settings: music/sound toggles, reduced camera shake option ([[Game Feel]]).
- [ ] Studio Access to API Services only used on test keys; live DataStore name and version correct.
- [ ] Legal/safety: age guidelines and policies checked in the Roblox docs ([[Official Docs and Links]]); chat/social features safe.

## Store page
- [ ] Icon, thumbnails and title/description ready ([[Store Art Guide]]).
- [ ] Description: what you do in one line, key features in 3 short bullets, kid-friendly wording, no false promises.
- [ ] Genre/audience settings correct, maturity questionnaire answered honestly.
- [ ] Analytics events live and whitelisted ([[Analytics Plan]]).

## Launch day
- [ ] Publish, join from a clean account on phone and PC, play 5 minutes.
- [ ] Watch the dashboard and the server logs for the first hours.
- [ ] Fix crashes and data issues first, balance second, content last.

## After launch (update plan)
1. **Week 1:** read retention (D1), first-session funnel and drop-offs; fix the biggest one; patch bugs fast.
2. **Every 1 to 2 weeks:** small update: a new item, area, quest chain or event, announced in-game with a banner.
3. **Monthly:** a bigger update and new thumbnails (test several active, keep 2 to 5).
4. **Events:** seasonal collections with free paths ([[Retention Systems]]), never pressure.
5. **Community:** read comments and reports, thank players, credit suggestions in update notes.
6. **Never break saves.** Version the data schema and migrate ([[Data Service Module]]).

Related: [[Publishing and Analytics]], [[Game Creation Process]]
