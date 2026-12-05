# Whisker Isles — Game Design & Build Plan

An offline 3D kitten adventure built in **Godot 4** for the **Samsung Galaxy Tab S9**, combining a cozy open-sea island exploration platformer with the playful morphs, secrets, badges, and quirky surprises of Roblox's **Kitten Game** (*Bro_IsThisReal*).

---

## Part 1: Core Plan — Whisker Isles

### 1. Overview & Plane-Ride Promises
- **Engine & Renderer**: **Godot 4** (`Mobile` Vulkan renderer), exported for Android ARM64 (Galaxy Tab S9 — Snapdragon 8 Gen 2, 11" 120Hz AMOLED).
- **Performance**: Locked **60 FPS** on battery for cool, long flight sessions, with an optional **120 FPS** toggle when plugged in.
- **Airplane Mode Ready**: 100% offline—no internet, no ads, no paywalls, and **no game over**.
- **Crash-Safe Auto-Save**: Automatically saves progress atomically (three saved games, `user://save_1.json` .. `save_3.json`, each with a `.bak` backup; picked on the title menu) on every unlock/collectible and on Android `NOTIFICATION_APPLICATION_PAUSED`.
- **Audio**: Cute meows, purrs, splashes, and playful sound effects with a prominent one-tap **Mute** button.

---

### 2. The World: One Open Ocean with 7 Islands

| Island | Theme & Platforming | What It Unlocks |
|---|---|---|
| **Home Meadow (Hub)** | Cozy cottage with wardrobe, mirror, and dock. Tutorial is built organically into exploring it. | Starting outfits, first **Dolphin** ride |
| **Beach Bay** | Sandcastles, bouncy crabs, floating rafts | **Swimming**, **Sea Turtle** ride |
| **Mushroom Forest** | Bouncy mushrooms, vines, fireflies | **Wall climb**, **Seahorse** ride |
| **Candy Clouds** | Jelly platforms, rainbow slides, cotton-candy floors | **Pounce dash**, candy skins |
| **Snowy Peaks** | Slippery ice, snowball rolling, cocoa cabin | **Leaf glide**, **Orca** ride |
| **Wizard's Tower** | Climb floor by floor: Library (moving books), Potion Lab (floating potion platforms), Star Room (magic portals), Clock Room (spinning stairs & gears), with a friendly Wizard Cat at the top. Each floor has a checkpoint (a fall only drops one floor) and hidden spell books. | **Wizard hat**, **wand**, **sparkle trail**, **Magic Spell** emote, **Magic Sparkle** skin |
| **Sky Castle (Finale)** | The hardest course, combining every ability (with fair checkpoints) | **Golden crown**, golden skins, **Royal Bow** emote |

#### Platforming Throughout
- **Collectibles per Island**: **5 Golden Yarn Balls**, hidden **Fish Coins**, and **1 secret costume**.
- **Metroidvania Backtracking**: New abilities unlock secret areas on islands she has already visited, rewarding exploration.
- **Zero Punishment**: Falling simply sparkles her right back to the last checkpoint.
- **Kid-Friendly Platforming Feel + Easy Mode**: Always-visible ground drop shadow directly beneath the kitten, forgiving coyote time (`0.18s`), jump buffering (`0.15s`), gentle ledge grab, and an **Easy Mode** toggle that adds jump assist.

---

### 3. Travelling Between Islands & Rides

- **Swim on a Dolphin**: Walk into deep water and a dolphin pops up so she hops on automatically. **Tap** to leap, **hold** to boost. Crossings take **30–60 seconds** across a completely safe sea, with **lighthouses** guiding her toward each island, plus **bubble rings**, **coins over the waves**, **spray ramps**, and **secret sandbanks**.
- **Cannons**: Every beach has a cannon. Aim at any already-visited island and launch in a high arc, steering gently in mid-air through **sky rings** for bonus coins. *Cannons are the quick way back; swimming is how she discovers new places.*
- **6 Unlockable Ride Animals**:
  1. **Dolphin** (starter ocean ride, leaps & boosts)
  2. **Sea Turtle** (dives under rocks)
  3. **Orca** (breaks ice barriers)
  4. **Seahorse** (double leap)
  5. **Narwhal** (secret ride with sparkle trail)
  6. **Giant Rubber Duck** (silly ride unlocked from the fishing minigame)
- **Ride Skins**: Rainbow, Galaxy, Golden, and Candy Stripes.

---

### 4. Her Kitten: Kitten Maker, Outfits, Companions & Emotes

- **12 Starter Breeds (from Kitten Maker)**: Snowy, Midnight, Tuxedo, Russian Blue, Patches, Ginger Tabby, Siamese, Calico, Persian, Maine Coon, Scottish Fold, Super Fluffy — plus more breeds unlocked through play.
- **Body & Coat Customization**:
  - *Body sliders*: Size (tiny kitten to big cat), slim to chubby, fluffiness, leg length, head size, ears (including folded), tail length, eye size, flat face.
  - *Coat patterns*: Solid, tuxedo, patches, tabby, calico, colourpoint — with any fur color and eye color.
- **Special Unlockable Skins**: Galaxy, Rainbow, Golden, Glow-in-the-Dark, Candy, Snowflake, Magic Sparkle (from the Wizard's Tower).
- **Outfits, Effects & Companions** *(chosen at the cottage wardrobe & worn everywhere, including on rides)*:
  - *Outfits & Accessories*: Hats (bows, flower crowns, beanie, pirate hat, wizard hat, golden crown), collars & bells, scarves, glasses, capes, fairy or angel wings, little backpacks, booties.
  - *Movement Trails*: Glitter, paw-print, bubble, and sparkle trails.
  - *Pet Companions*: Butterfly, tiny bird, or mouse friend that follows her around.
- **Icon-Only Emote Wheel** *(one big button, zero reading required)*:
  - *Starter Emotes*: Sit, Meow, Stretch, Wave a paw, Roll over.
  - *Unlockable Emotes*: Loaf (tucked-paws sit), Groom, Purr with hearts, Curl up & sleep, Happy dance, Zoomies, Pounce on a butterfly, **Magic Spell** (Wizard's Tower), **Royal Bow** (Sky Castle).

---

### 5. How Unlocking Works

| Earned By | Unlocks |
|---|---|
| **Fish Coins** (everywhere) | Outfits, colors, and ride skins in the cottage shop |
| **Golden Yarn Balls** (5 per island) | New islands, the cannon network, and new abilities |
| **Secrets** (hidden areas, spell books) | Rare costumes, breeds, and the **Narwhal** |
| **Finishing an Island or the Tower** | Its signature reward: a hat, a ride, or an emote |
| **Minigames** (fishing, yarn chase, ghost time-trial races) | Fish coins, the **Giant Rubber Duck**, and silly outfits |

---

### 6. Godot 4 Architecture & Core Build Order

- **Unified Kitten Rig**: One shared skeleton, blendshape/bone-scale sliders, and shader-driven coat system so all 12+ breeds, body proportions, outfits, and special skins work seamlessly across every animation and ride.
- **Tab S9 Touch Layout (Landscape)**: Floating dynamic left thumbstick, right-side drag camera orbit with gentle auto-follow + pinch zoom, big bottom-right action icons (Jump, Ability/Pounce, Meow, Interact/Emote Wheel), and top bar icons (Map/Cannons, Easy Mode, Mute).
- **Vertical-Slice Build Order**:
  1. **Kitten & Controls on Home Meadow** — Realistic Kitten Maker rig, cottage wardrobe/mirror/dock, touch controls, auto-save, first APK test on Galaxy Tab S9.
  2. **Graphics, Ocean & Dolphin to Beach Bay** — Stylized water, automatic dolphin boarding, leaping/boost rings, Beach Bay island, Swimming & Sea Turtle.
  3. **Coins, Yarn Balls, Wardrobe, Saving, Emote Wheel & Cannons** — Full progression loop, shop unlocks, sky-ring cannon travel.
  4. **More Islands, Abilities & Rides** — Mushroom Forest (Wall Climb, Seahorse), Candy Clouds (Pounce Dash), Snowy Peaks (Leaf Glide, Orca), and the 4-floor Wizard's Tower.
  5. **Sky Castle, Minigames, Polish & Plane Test** — Finale course, Fishing/Yarn Chase/Time-Trial races, Airplane Mode & battery endurance testing on Galaxy Tab S9.

---

## Part 2: Extras Inspired by Roblox's *Kitten Game* (*Bro_IsThisReal*)

These modular additions bring the signature charm, humor, secrets, and "social toybox" feel of Roblox's *Kitten Game* into **Whisker Isles**, grouped into 3 tiers so you can pick exactly what goes into v1.

### Tier 1 — High-Impact / Low-Effort "Instant Roblox Feel" (Recommended for v1)
1. **Rescuable Hidden Kittens + Pop-Up Badges**
   - Hide 2–3 named quirky kittens per island in playful spots (e.g., *Mint* tangled in Mushroom Forest vines, *Powder* asking for 7 glowing flowers, *Pebble* inside a Beach Bay tunnel, *Choco* behind a Candy Clouds cake).
   - Approaching shows a glowing Roblox-style **Tap Prompt**; rescuing triggers a cheerful **"Badge Unlocked!"** banner, unlocks that kitten morph, and sends the rescued friend to hang out at Home Meadow.
2. **Morph-Anywhere HUD Button + Glowing Morph Pads + Badge Wall**
   - Keep the Cottage Wardrobe for deep Kitten Maker customization, and add a quick **Morph Menu button** right on the HUD (with an **Inspect** preview card!) plus glowing physical **Morph Pads** on Home Meadow so she can swap breeds/skins anytime.
3. **Gemstone Dolphins**
   - Direct nod to *Kitten Game*: unlockable **Sapphire, Emerald, Ruby, and Amethyst Dolphin** skins (plus a secret **Starlight/Null Dolphin**) earned through ocean discoveries and milestones.
4. **XP Level Bar & Prop Emotes**
   - Everything (coins, rings, rescues, minigames) fills a joyful XP bar. Key milestones unlock iconic *Kitten Game* flexes: **Toy Trumpet Prop Emote** (Level 10), **Neon Antlers** (red, blue, green, pink, yellow), **Bubble Wand Prop**, and a **Grand Level Crown**.
5. **Interactive Consumables (Magic Milk & Tiny Berry)**
   - Nod to *Kitten Game*'s Milk consumable: drink **Magic Milk** to temporarily turn into a goofy Giant Kitty, or eat a **Tiny Berry** in the Wizard's Tower Potion Lab to shrink super smol and squeeze through secret mouse-holes!

### Tier 2 — Living Social & Magical Extras (Great for Milestones 3–4)
6. **Offline "Cozy Server" AI Kittens**
   - 8–12 named AI kitten friends roaming Home Meadow and islands (wearing varied breeds/hats and toggleable Roblox-style floating name tags). They **meow back** with icon bubbles (`♥`, `♫`, `?!`), **copy her emotes** (Loaf, Dance, Trumpet), and up to 4 join a **"Follow Me!" Kitten Squad** parade (even riding beside her!).
7. **Unique Active "Cat Powers" per Special Morph** *(with HUD cooldown ring & Inspect card)*
   - **Choco / Candy Cat**: Spawns a circle of 8 bouncy cakes — AI kittens run over to eat them with cronch sounds & confetti bursts!
   - **Aurum Cat (*Auric Shift*)**: Tap to cycle coat into shiny metallic gold, rose gold, silver, or crystal!
   - **Moon Cat (*Bioluminescence*)**: Toggle glowing alien-cat antennae orbs in changing neon colors (extra magical at night!).
   - **Clover / Flower Cat**: Leaves a trail of rainbow ribbons or blooming flowers on every step.
   - **Lost Kitty (*"Huh?"*)**: Plays a hilarious wide-eyed *"Mrow?!"* meme sound that makes nearby AI kittens tilt their heads.
8. **Witch's Cauldron Spell Memory & 7-Item Island Hunts**
   - **Witch's Cauldron** *(Wizard's Tower Potion Lab)*: Watch the Wizard Cat toss 3 colorful glowing ingredients into a bubbling pot, then repeat the order for fireworks & coins.
   - **7-Egg / 7-Flower Single-Visit Hunts** *(nod to Egg Hunter & Powder Kitten)*: Find 7 hidden painted eggs on Home Meadow or 7 glowing flowers in Mushroom Forest for a surprise badge & accessory.

### Tier 3 — Quirky Stretch / Post-Flight Bonus Extras (Optional Delight)
9. **Secret Appliance Portal ("Washing Machine" -> Cozy Toyrooms!)**
   - A kid-friendly, zero-scary nod to *Kitten Game*'s weird elevator & backrooms dimensions (*Infinite Corridors* / *The End*).
   - Crawl into a rattling magic washing machine in the cottage laundry nook to warp to the **Cozy Toyrooms** — bright pastel pillow-fort hallways hiding **Glitch Cat**, a silly elevator, and a **5-Room "Spot the Funny Difference"** challenge (`CAT.EXE` -> *"Why is the sofa upside-down?!"*) to unlock **Lost Kitty** and the **Starlight Dolphin**.
10. **Rotating "Party Bell" Lobby Mini-Events + Day/Night & Photo Mode**
    - Every few minutes (or whenever she rings Home Meadow's **Party Bell**), an optional pop-up invites her and the AI kittens to play **Red Light, Green Light** (giant sleepy Mama Cat — freeze in a Loaf pose!) or **Simon Says** (copy Wizard Cat's icon emotes).
    - **Sun / Sunset / Starry Night** toggle (makes Glow-in-the-Dark skins, fireflies, and Moon Cat shine) + a **Selfie / Photo Mode** snap button.

---

## Part 3: Feature Notes & Future Ideas

### Cat School (with Teacher Cat NPC & Mini-Games) *(Built on Home Meadow!)*
- **Location & Vibe**: Add a cozy **Cat School** building (on Home Meadow or its own dedicated spot/island) with desks, a chalkboard, and playful classroom props where AI classmate kittens can also hang out.
- **Teacher Cat NPC**: A friendly, dressed-up **Teacher Cat** NPC inside/outside the school who welcomes the player and lets her pick a school-themed mini-game (icon-only picker, kid-friendly, zero reading required).
- **Separate Mini-Game Spaces ("Takes You Somewhere Else")**: Starting a class/mini-game warps the player (and AI kitten classmates) out of the main island into a dedicated mini-game arena/course, then returns her cleanly to the Cat School afterwards with rewards (Fish Coins, XP, and optional school-themed outfits/badges).
- **School-Type Mini-Games**:
  - **Stop / Go (Red Light, Green Light)**: Takes you to a dedicated playground/course where the Teacher Cat calls Stop and Go (clear visual/audio cues — e.g., green light / red light, freeze in a sit or loaf pose when Teacher turns around); zero-punishment reset (getting caught gently sparkles you back a few steps or to the start line).
  - **Additional school mini-game ideas**: *Simon Says / Emote Class* (copy the Teacher Cat's icon emotes), *Musical Cushions* (musical chairs with cozy cat beds), *Chalkboard Color/Pattern Memory* (step on matching tiles), and *Recess Obstacle Relay* (mini playground race with AI classmates).
