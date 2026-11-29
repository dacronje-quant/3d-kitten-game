# 3D Kitten Game — Design & Implementation Plan

A cozy, joyful 3D open-world kitten game inspired by Roblox's **Kitten Game** (*Bro_IsThisReal*), designed to be **even better for solo offline play on a Samsung tablet during a plane ride**.

---

## 1. Core Design Goals (Built for a Plane Ride)

- **100% Offline in Airplane Mode**: Packaged as an installable **Progressive Web App (PWA)** hosted on GitHub Pages (with an optional Capacitor Android `.apk` wrapper). Open it once on Wi-Fi before the flight, tap **Add to Home Screen / Install**, and it runs full-screen completely offline.
- **Zero Ads, Zero Paywalls, Zero Frustration**: Every cat morph, hat, and zone is unlocked purely by playing and exploring. No timers, no "game over" screens, no internet logins.
- **Tablet-First Touch Controls**: Designed for landscape mode on a Samsung Galaxy Tab—comfortable for small hands, with big colorful icon buttons (minimal reading required).
- **Smooth & Battery-Friendly**: Stylized low-poly 3D graphics (Three.js + WebGL) targeting a steady 60 FPS without draining the tablet battery or overheating.
- **Airplane-Friendly Audio**: Synthesized Web Audio sound effects (cute meows, purrs, boings, splashes) with a prominent one-tap **Mute** toggle in the top corner.

---

## 2. Controls & Tablet UX (Landscape)

| Input | Location | Behavior |
|---|---|---|
| **Virtual Joystick** | Bottom-left | Smooth 360° movement; push to edge to trot/run |
| **Camera Orbit** | Drag right half of screen | Smooth 3rd-person rotation around the kitten + pinch-to-zoom |
| **Jump** | Bottom-right (big) | Kitty hop + double-jump (or flutter glide for Bee Cat) |
| **Zoomies** | Bottom-right | Burst of speed with sparkle/dust trail |
| **Meow** | Bottom-right | Cute pitch-matched meow + floating music notes/hearts; nearby AI kittens meow back! |
| **Pounce / Swat** | Bottom-right | Bats yarn balls, knocks over cups/blocks, catches butterflies & fish |
| **Emote Bar** | Top/Right drawer | Sit, **Loaf**, Nap/Sleep, Happy Spin, **Trumpet Emote** (nod to *Kitten Game*) |
| **Quick Menus** | Top bar | **Morphs** (cat icon), **Dress-Up** (hat icon), **Day/Night** (sun/moon), **Map Teleport**, **Mute** |

---

## 3. Cat Morphs & Breeds

Players can switch morphs anytime from the visual Morph Menu. Every kitten has animated ears, tail wag/swish, blinking eyes, and walking/jumping/loafing poses.

### Starter Kittens (Unlocked Immediately)
1. **Orange Tabby** — classic playful striped kitty
2. **Calico** — white, orange, and dark patches
3. **Tuxedo** — sleek black with white paws & bib
4. **Siamese** — cream coat with dark ears, mask, and tail
5. **Tiny Baby Kitten** — extra smol size, oversized eyes, higher-pitched squeaky meow!

### Unlockable Special Morphs (Earned with Fish Treats)
6. **Shark Cat** — wears a cute shark hood/fin, swims super fast in water
7. **Galaxy Cat** — deep starry coat that leaves glowing star sparkles
8. **Rainbow Cat** — pastel/bright coat with a rainbow ribbon trail during Zoomies
9. **Bee Cat** — yellow/black stripes with tiny fluttering wings and floaty double-jump
10. **Snow / Frost Cat** — icy blue & white coat that leaves sparkling snowflakes
11. **Fluffy Ragdoll / Giant Loaf** — extra chubby, ultra-bouncy jump

---

## 4. Dress-Up & Accessories

Mix and match accessories onto any cat morph:
- **Hats**: Royal Crown, Pink Bow, Cozy Beanie, Wizard Hat, Flower Crown, Sun Hat, Bunny Ears
- **Glasses**: Star Shades, Heart Glasses, Cool Sunglasses
- **Back & Neck**: Fairy Wings, Superhero Cape, Gold Bell Collar, Cozy Scarf, Mini Backpack

---

## 5. Open-World 3D Map (5 Seamless Zones)

All zones are connected on one vibrant island so she can freely roam or use the quick **Map Teleport** buttons if she wants to jump straight to a favorite spot.

1. **Cozy Cat House (Spawn Hub)**
   - Oversized sofa and pillows to bounce on
   - Multi-level **Cat Tower** to climb to the top perch
   - **Cardboard Boxes** to hop into (*"If I fits, I sits"*)
   - Kitchen counter with stackable cups/mugs she can playfully swat onto the floor (with a reset button!)
2. **Sunny Backyard & Playground**
   - Giant rolling **Yarn Balls** with bouncy physics
   - **Trampoline** that launches her high with confetti
   - **Slide** she can ride down
   - Meadow with fluttering **butterflies** to chase and pounce on
3. **Splashy Beach & Fish Pond**
   - Shallow turquoise water to splash and swim in
   - Stepping stones & jumping fish in the pond
   - Sandcastles to knock over and rebuild
   - Coastal **Lighthouse** with a spiral ramp up to a secret Fish Treat
4. **Secret Treehouse & Rainbow Obby**
   - Gentle, kid-friendly floating pillow/cloud platforms (wide, forgiving, easy checkpoints)
   - Leads up to a cozy **Treehouse Hideout** with telescopes, cushions, and a giant rainbow slide back to the ground
5. **Snowy Winter Island** *(a nod to Kitten Game's winter island!)*
   - Connected by a wooden bridge
   - **Frozen Ice Pond** for slippery, giggly ice-skating zoomies
   - Cozy **Igloo** with warm glowing lantern inside
   - Friendly snowmen to boop and glowing aurora lights in Night Mode

---

## 6. Keeping It Fun for a Whole Flight (Activities & Mini-Games)

- **Collectibles & Exploration**:
  - **Golden Fish Treats** (50+ hidden across roofs, treehouse, beach, igloo, cat tower) to unlock special morphs and accessories.
  - **Progress Tracker**: Visual star/fish counter with cheerful celebration confetti on every unlock.
- **Friendly AI Kitty Companions (Offline Social Feel)**:
  - 6–8 adorable NPC kittens roaming the world—some nap in boxes, some bat yarn balls, some wander the beach.
  - When she **Meows** near them, they turn, display a floating heart, and meow back!
  - Tapping a **"Follow Me!"** emote lets a little parade of kittens follow her around the map.
- **Mini-Games (Replayable Anytime)**:
  - **Chase the Laser Dot**: A glowing red dot zips around the backyard—pounce on it to rack up combos and earn bonus treats.
  - **Red Light, Green Light** *(nod to Kitten Game)*: Sneak toward a giant sleepy Mama Cat when she's napping, freeze in a Loaf pose when she wakes up!
  - **Yarn Ball Soccer**: Push the giant yarn ball into the backyard goal for fireworks & cheers.
- **Day / Sunset / Starry Night Toggle**:
  - Instant sky lighting switcher—Starry Night adds fireflies, warm glowing house windows, and northern lights over the Winter Island.

---

## 7. Technical Architecture

- **Engine**: **Three.js** + **TypeScript** + **Vite** (fast load, tiny bundle, rock-solid 60 FPS on Android tablets, no heavy runtime overhead).
- **3D Models**: Procedurally built stylized low-poly 3D geometry (smooth rounded shapes, expressive faces, articulated legs/tail/ears) so the entire game is lightweight, loads instantaneously, and has zero broken external asset dependencies.
- **Offline Packaging**: `vite-plugin-pwa` (Workbox service worker) caching 100% of JS/CSS/HTML/icons for true Airplane Mode execution.
- **Persistence**: `localStorage` automatically saves unlocked morphs, equipped outfit, collected fish treats, and audio preference.
- **Deployment**: GitHub Actions auto-deploys to **GitHub Pages** (`https://dacronje-quant.github.io/3d-kitten-game/`) so you can open it directly on the Samsung tablet and tap **Install App**.

---

## 8. Phased Build Roadmap

### Phase 1 — Playable Tablet MVP
- Project scaffold (Vite + TypeScript + Three.js + PWA)
- Articulated 3D Kitten model with animations (idle, walk, run, jump, loaf, sit, spin)
- Tablet touch controls (floating joystick, drag camera, Jump / Zoomies / Meow / Emote buttons)
- Cozy House + Sunny Backyard starter map with collision & jumping platforms
- 5 Starter Cat Morphs + Web Audio cute meow/jump sounds + Mute toggle
- Deploy to GitHub Pages for immediate testing on the Samsung tablet

### Phase 2 — Full 5-Zone World, Toys & Unlocks
- Add Splashy Beach, Secret Treehouse Rainbow Obby, and Snowy Winter Island
- Interactive physics toys: yarn balls, trampolines, slides, cardboard boxes, swattable cups
- 50+ collectible Golden Fish Treats with save persistence
- Unlockable Special Morphs (Shark, Galaxy, Rainbow, Bee, Snow, Ragdoll) with unique quirks/trails
- Full Dress-Up Menu (hats, glasses, wings, collars)

### Phase 3 — Living World, Mini-Games & Flight Polish
- Friendly AI NPC kittens (wandering, napping, meowing back, "Follow Me!" parade)
- Mini-games: Laser Dot Chase, Red Light / Green Light, Yarn Ball Soccer
- Day / Sunset / Starry Night toggle with fireflies & aurora
- Tablet optimization pass (frame pacing, battery efficiency, touch ergonomics, offline verification)
