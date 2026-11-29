# AvyChat
> Shortens loot, currency, reputation, and quest lines in chat.

AvyChat is not a chat replacement. It rewrites the system lines Blizzard prints for gains and quests, and leaves everything else alone. Built for Retail and WoW Forever.

## Limitations

Blizzard blocks addons from changing quest and quest reward lines in dungeons, raids, boss encounters, Mythic+ and PvP. Inside those, "Quest accepted", "completed", and quest money and experience lines keep Blizzard's wording. AvyChat prints a notice the first time this applies in a session.

Loot, money, currency, reputation, experience, honor, and skill-up lines are not affected.

## What it looks like

```
+ [Depleted Stoneborn Heart] x6
+ Bob: [Darkhaven Soul Lantern] x2
+ [Anima] x30
+ 41g 71s 20c
+ 187 Reputation: Court of Harvesters
- 75 Reputation: Council of Dornogal
~ Honored: Gelkis Clan Centaur
+ 172 XP: Hungry Rooter (+86 rested)
+ 7850 XP
+ 120 Honor
+ Skinning: 75
~ Accepted: Golden Fields Forever
~ Completed: Goldfield's War
~ Achieved: [Level 10]
```

- Money uses the coin icons
- Items and currencies keep their quality colour, and other players' names their class colour
- Factions are coloured like the reputation panel's bars: by standing, blue for renown, green for friendships
- Quests are coloured by difficulty, and so are mobs in experience lines once you have seen them as a target, mouseover, or nameplate
- Group and raid experience adjustments are dropped, and rested bonuses are kept
- A line AvyChat does not recognise stays as Blizzard wrote it. Every client language is supported

## Configuration

Open the settings with `/avychat` or through Options → AddOns. Each kind of line can be turned off to keep Blizzard's wording:

- Your loot
- Other players' loot and money
- Currency
- Reputation, with an optional standing and progress such as `(Honored 3400/12000)`
- Experience
- Honor
- Skill-ups
- Quests accepted and completed
- Achievements

Your own money is always shortened.

## Support & Connect

- GitHub: [AvyAddons](https://github.com/AvyAddons)
- Twitter: [@Avyiel7](https://twitter.com/Avyiel7)
- Patreon: [Avyiel](https://patreon.com/avyiel)
- PayPal: [https://paypal.me/lvienna](https://paypal.me/lvienna)
