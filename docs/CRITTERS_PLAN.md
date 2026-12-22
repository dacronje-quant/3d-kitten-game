# Hidden Critters: 100 friends to find

> **Status: built, not merged.** Branch `feature/critter-book`, cut from `main` 69011f5. All 100
> critters, the Critter Book, the pop, the dock button, map counters and rewards are in;
> section 11 lists where the build differs from this plan and what is still to do.

100 animals are hidden all over Whisker Isles: real ones, ones from old stories and a
few that only live here. She finds them by exploring, climbing, listening and meowing.
Each one she finds goes into her **Critter Book**, which shows how many she has found and
how many are still hiding, everywhere and on each island.

| | |
|---|---|
| **How many** | 100: **65 Real**, **26 Legend** (myths, legends and fairy tales from around the world), **9 Wonder** (made up, only on Whisker Isles) |
| **Rarity** | 40 ★ Common · 32 ★★ Rare · 18 ★★★ Epic · 10 ★★★★ Legendary (one big quest per place) |
| **Where** | Home Meadow 12 · Beach Bay 10 · Mushroom Forest 10 · Candy Clouds 9 · Snowy Peaks 10 · Wizard's Tower 9 · Fairy Ballet Isle 9 · Jungle Forest 11 · Sky Castle 8 · Whisker Sea 12 |
| **Finding one** | Walk up to it. If a time of day, a meow, a ride or a climb is needed, the book's hint shows a picture of it |
| **The view** | The Critter Book: a dock button with the count on it, a page per place, a card per critter (photo when found, dark shape with picture hints when not) |
| **Feel** | Nothing to fail, no timers, nothing missable. Found critters stay where they live and say hello every time she comes back |

---

## 1. How finding works

### Every hiding critter gives itself away

So that a five-year-old can find them without reading:

1. **Its own call.** Every few seconds (4 to 8 s, random) it makes its sound: a squeak, a
   ribbit, a tap-tap, a snore. The sound is 3D, so it comes from the right side of the
   screen, and it reaches about 25 m.
2. **A tell.** Within about 15 m there is something to see: leaves rustling, bubbles, Zzz,
   a tail poking out, footprints, a little glow at night.
3. **Meow sonar.** When she meows, every critter that is still hiding within 30 m answers
   with its call, and a puff of musical notes rises from where it hides. The notes draw on
   top of walls and trees for a second and a half (no depth test), so she can see which way
   to go. Critters she has already found answer with hearts, so she learns that meowing is
   how you say hello. This turns the meow button, which she already loves, into the main
   way to hunt.
4. **A picture bubble (no words).** Close to one that wants something, a round speech
   bubble over it shows the very button to press, with a little hand tapping on it
   (`CritterHints`, from `Critter.hint`):
   - **meow:** the blue meow button;
   - **sit, nap:** the gold action button with the sit or nap picture;
   - **play:** the gold slide, swing or spin button, or the pink jump button by a
     trampoline;
   - **an emote:** that emote's petal from the wheel, with the small emote button beside it;
   - **the wrong time of day:** the day-and-night button showing the time it comes out
     (within 12 m);
   - **a sea friend's ride:** a dolphin.

   The real button on screen glows and sends out rings to match (`TouchControls.nudge`),
   and in the emote wheel the right petal glows (`EmoteWheel.wanted`). At most two bubbles
   show at once, the nearest first.

### Found!

A critter counts as found when **all three** are true:

- she is right up next to it, within its **find radius**: about 1.5 m on the ground (a
  bit more for a big one), 2 m for one on a perch, 6 m at sea (steering a ride is
  rougher). Walking past at a distance never finds one;
- its **condition** is met (night, a meow, sitting still, a ride... see the tables);
- it is **on screen** (inside the camera's view and not behind a wall: one ray from the
  camera).

Then, all in about two seconds and with no button to press:

1. It pops out and does its **reveal** move (the snail's eyes pop out, the owl turns its
   head right round, the octopus flashes from grey to orange).
2. A soft camera *click*, and the corners of the screen frame it like a photo for a moment.
   No white flash (see "No white flash and no flicker" in `.claude/skills/add-character`).
3. A **polaroid** of it (its real 3D photo, from `UiStage.shot`) flies into the Critter Book
   button in the dock, the count on the button ticks up, and a short "NEW!" pop shows its
   picture, its name and **48 / 100**.
4. Coins and XP (section 4), a light hit-stop, and a gentle rumble on a pad.

Her kitten does her happy face (^ ^) the whole time.

### After that it's a friend

- It stays where it lives. It notices her when she comes near: turns, waves, makes its
  call, with hearts.
- The action button shows a heart next to it: **pet** it (reuse `PetSpot`) and it does its
  trick (the bunny does a binky, the peacock fans its tail).
- In the book she can play its sound and hear its fun fact.

---

## 2. The Critter Book (the view)

### Opening it

| | |
|---|---|
| Touch | A new dock button, top right, next to the map: an open book with a paw print on it, and a little round **count badge** (47) |
| Keyboard | **C** (not used yet) |
| Gamepad | Start opens the map as now; in the map, **Y** flips to the book (the D-pad is full) |
| From the map | Every island pin gets a paw counter (**3 / 10**); tap it to open the book at that island's page |
| First time | The book doesn't exist until the first find. The Ladybug (#1), right by the cottage door, gives it to her: the book flies into the dock with a sparkle trail |

It opens like the other menus (`UiTheme`, springs open, `UiTheme.dismiss` to close), with the
music muffled behind it.

### The cover page: how many found, how many still hiding

```
┌───────────────────────────────────────────────────────────────────────────┐
│  [X]                    🔍🐾   47 / 100                                   │
│                    ████████████████████░░░░░░░░░░░░░░░░   (big jelly bar) │
│                                                                           │
│      🌿 31 / 65            ⭐ 12 / 26             🍭 4 / 9                │
│        Real                  Legend                Wonder                 │
│                                                                           │
│   ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐        │
│   │  (oak)  │  │ (castle)│  │(toadst.)│  │ (cake)  │  │(mountn) │        │
│   │ ◔ 9/12  │  │ ◑ 6/10  │  │ ◔ 4/10  │  │ ● 9/9 ★ │  │ ◔ 3/10  │        │
│   └─────────┘  └─────────┘  └─────────┘  └─────────┘  └─────────┘        │
│   ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐        │
│   │ (tower) │  │(musicbx)│  │(temple) │  │ (keep)  │  │ (waves) │        │
│   │ ◔ 2/9   │  │ ◑ 5/9   │  │ ○ 0/11  │  │ 🔒 20🧶 │  │ ◔ 4/12  │        │
│   └─────────┘  └─────────┘  └─────────┘  └─────────┘  └─────────┘        │
│                                                                           │
│            [ ALL ]   [ ✓ found ]   [ ? hiding ]                           │
└───────────────────────────────────────────────────────────────────────────┘
```

- **The big number** is a 3D magnifying glass with a paw print (`UiStage.make`) and
  **47 / 100** in puffy Whisker Round, with a jelly progress bar under it.
- **Three kind counters**, each a picture and a number: a leaf for Real, a star for Legend,
  a lollipop for Wonder.
- **Ten place tiles** laid out like the map (Home Meadow first, the sea last). Each shows
  the island's landmark picture, a ring that fills up, and **found / total**.
  - All found: the tile turns gold and gets a sticker star, and the island's map pin gets
    a gold paw.
  - Sky Castle before 20 Golden Yarn: a padlock and **20 🧶**, exactly as the map shows it
    (the Kid UI rule: what's locked shows a padlock and what opens it).
- **Three filters**, as pictures: all, found (a tick), still hiding (a question mark in a
  bush). They apply to every page.

### A place page

```
┌───────────────────────────────────────────────────────────────────────────┐
│  [<]  (sandcastle)  Beach Bay        ◑ 6 / 10        [ ALL ][ ✓ ][ ? ]   │
│                                                                           │
│  ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐                             │
│  │ 📷   │ │ 📷   │ │ ▓▓▓  │ │ 📷   │ │ ▓▓▓  │   📷 = colour photo          │
│  │ crab │ │turtle│ │  ?   │ │octop.│ │  ?   │   ▓▓▓ = dark silhouette      │
│  │ #12 ●│ │#13 ●●│ │#14 🌅│ │#15 ●●│ │#16 🧗│   hint chips under unfound    │
│  └──────┘ └──────┘ └──────┘ └──────┘ └──────┘                             │
│  ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐                             │
│  │ 📷   │ │ 📷   │ │ ▓▓▓  │ │ 📷   │ │ ▓▓▓  │                             │
│  │ ...  │ │ ...  │ │🌅 🐬 │ │ ...  │ │🐚x3  │                             │
│  └──────┘ └──────┘ └──────┘ └──────┘ └──────┘                             │
└───────────────────────────────────────────────────────────────────────────┘
```

- Two rows of polaroid cards (up to 12 fit; the sea page has 12).
- **Found card:** the critter's colour photo on a little round of its ground (sand, grass,
  snow, cloud), its name in one or two words, its number (**#15**), rarity dots (1 to 4)
  and a coloured ribbon for its kind (green Real, purple Legend, pink Wonder).
- **Not found card:** the same photo drawn as a dark blue silhouette with a soft glowing
  "?", and **up to three hint chips** (section 5). The silhouette alone is half the fun:
  "that one has a long neck!"
- Swipe or tap the arrows for the next place. The cards come in with a little stagger.

### A critter's page

- **Found:** the live 3D critter on a turntable (`UiStage.make`), doing its idle. Drag to
  spin it; tap it and it does its trick and makes its sound. Big name, its number, rarity,
  kind ribbon and the island's picture. A **speaker button** reads its fun fact aloud. A
  **pin button** opens the map at where it lives, for a grown-up helping out.
- **Not found:** the silhouette, the hint chips at full size, and the speaker reads the
  spoken hint ("Look up on the roof of the little house!").

### The "NEW!" pop and the HUD

- The pop is a polaroid that slides in from the side over the play view, with the
  critter's photo, name and the new total, then flies to the book button. It never stops
  the game and never needs a tap.
- On the 10th, 20th... find (and when a place is complete) the reward comes after it
  through `RewardPop.spawn()`, as the other rewards do.
- **Easy Mode:** the book button glows warmer as she gets within 30 m of a critter that is
  still hiding, and the meow sonar reaches 45 m instead of 30 m.

---

## 3. The rules every critter follows

- **Always there.** Every critter can be found on every visit; nothing goes away for good.
  Ones that need a time of day show that time's picture (sun, sunset, moon) in their hint,
  and the sun button in the dock, or a nap in bed, changes it at any time.
- **Quests keep their steps.** A legendary's steps are saved one by one
  (`Game.critter_steps`), so leaving halfway loses nothing.
- **Chases are short and friendly.** A critter that runs (the bunny, the sandpiper, the
  white stag) stops after two or three hops and waits. Nobody runs away for good, and a
  dash never scares anybody off.
- **They never block anything.** No critter stands on a climb pad, in a doorway, on a slide
  or on a race mat. Each one claims its patch of ground like any prop (`Island._plan_ground`,
  `_taken`, `KittenCrowd.avoid`).
- **Toy size.** Small animals are big enough to spot next to the 1 m kitten. Along
  their longest axis the ladybug measures 47 cm, the mouse 43 cm and the snail 50 cm.
  The elephant calf measures 1.8 m and the whale shark 12 m.
- **Befriended, not caught.** No nets, cages or jars anywhere. She takes a photo and makes a
  friend.

---

## 4. Rewards

### Every find

| Rarity | Coins | XP |
|---|---|---|
| ★ Common | 2 | 15 |
| ★★ Rare | 4 | 30 |
| ★★★ Epic | 8 | 50 |
| ★★★★ Legendary | 20 | 120, and the critter's own item (see its quest) |

For scale: a rescued kitten gives 15 coins and 75 XP.

### Milestones (total found)

| Found | Reward |
|---|---|
| 1 | The **Critter Book** itself |
| 5 | **Explorer Hat** (hat) |
| 10 | **Binoculars** (face). While she wears them, every critter still hiding within 30 m has a faint sparkle outline, and tells reach twice as far |
| 20 | **Paw-Print Backpack** (back, flat like the other packs) |
| 25 | **A buddy** (phase 4): pick any found critter (not a legendary or a sea giant) to follow her round and copy her emotes |
| 30 | **Leaf Cape** (back) |
| 40 | **Dragonfly Wings** (back; they fly like every pair of wings) |
| 50 | **"Hello, friends!"** emote: every critter she has found on this island comes out and waves |
| 60 | **Hippocampus** sea friend skin for the seahorse ride |
| 75 | **Critter Parade**: found critters take turns visiting Home Meadow, a few at a time |
| 90 | **Golden Binoculars** (face; they show critters still hiding from 60 m) |
| 100 | **Phoenix Wings** (back; they fly and leave a trail of gold sparks), a gold cover for the book and the **Keeper of the Isles** badge |

### Sets

| Set | Reward |
|---|---|
| Every critter in one place | A gold tile and sticker in the book, a gold paw on the map pin, and the island's friend (Pebble, Mint, Choco...) cheers when she arrives |
| All 65 Real | **Nature Explorer** badge |
| All 26 Legend | **Legend Keeper** badge |
| All 9 Wonder | **Wonder Finder** badge |

All badges go through `Game.unlock_badge()`. The Badge Wall in the cottage stays the rescue
kittens' wall; the book shows its own three badges on its cover.

---

## 5. Hints, so a five-year-old never gets stuck

1. **Tells and meow sonar** (section 1) do most of the work.
2. **Hint chips** on every hiding critter's card. Each is a picture she already knows from
   the game:

   | Chip | Means |
   |---|---|
   | The place's picture (oak, cottage, dock, sandcastle, slide...) | Where to look |
   | ☀️ / 🌅 / 🌙 (the dock's sun button pictures) | Only by day / at sunset / at night |
   | Cat face (the meow button) | Meow near it |
   | Up arrow on a landmark | Up a climb |
   | Wings / leaf (the jump button pictures) | Fly up to it / glide down to it |
   | Dolphin | Ride a sea friend to it |
   | An activity's own icon (`Interactable.Icon`: swing, slide, sit, sleep, music...) | Do that thing nearby |
   | Paw prints | Follow a trail |
   | Emote picture (wave, dance, purr) | Do that emote near it |
   | Padlock + what opens it | Not yet (20 🧶, 99 friends, the chest) |

3. **Spoken hints** on the critter page (one short sentence each, in the same voice as the
   fun facts).
4. **Ratatoskr (#48), once found,** brings her a letter whenever she meows at his pine: it
   shows one critter still hiding, with its silhouette and its place's picture.
5. **Easy Mode** and the **Binoculars** (sections 2 and 4).

---

## 6. The 100

Kinds: **Real**, **Legend** (from old stories, myths and fairy tales), **Wonder** (made up,
only on Whisker Isles). Rarity: ★ Common, ★★ Rare, ★★★ Epic, ★★★★ Legendary.
The **kit** at the start of each look is the body it is built from (section 7).

Places are given by the things already on each island. Where a critter needs something new
(a pond, a nest, a cave), it says **new**.

### Home Meadow (12): the place to learn how it works

Mostly easy, close to the paths, so the first ten finds come quickly. #100 lives here too.

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 1 | **Ladybug** | Real | ★ | On the big flower by the cottage door | Walk up. The first find: it gives her the Critter Book | **Bug.** Red dome, seven black spots, black head. Opens its wing cases, flies a loop, lands on her nose | Ladybugs eat tiny bugs that nibble plants, so gardeners love them. |
| 2 | **Bunny** | Real | ★ | Flower beds behind Paw Park | It hops to a second bush, then a third, and waits there | **Quad.** Round, brown, floppy ears, cotton tail. Twisty jump in the air when found | When a bunny is really happy it jumps and twists in the air. That's called a binky! |
| 3 | **Duck and ducklings** | Real | ★ | Paddling along the shore by the dock | ☀️ Walk out on the dock | **Bird** mum and three **Round** ducklings in a line. Quack, tail wiggles | Ducklings follow the first grown-up they see, all in a line. |
| 4 | **Red Squirrel** | Real | ★ | On a branch of the giant oak, just past the first lantern | Climb the oak | **Quad.** Rusty red, tufted ears, huge curly tail. Chatters, holds out its acorn | Squirrels bury nuts for winter. The ones they forget can grow into new trees! |
| 5 | **House Mouse** | Real | ★★ | A mouse hole by the cottage bookshelf | Sit on the window seat (or loaf) near it for 3 seconds: it tiptoes out | **Quad**, tiny. Grey, pink ears and tail. Nibbles a crumb of cheese, then shares it with her | Mice squeak to each other, and lots of their squeaks are too high for people to hear. |
| 6 | **Garden Snail** | Real | ★ | Halfway up the rain barrel on the Roof Yarn route | Climb onto the rain barrel | **Shell.** Swirly brown shell, soft yellow body. Eyes pull in, then pop back out | A snail's shell grows with it, so it never has to move house. |
| 7 | **Robin** | Real | ★ | On the cottage roof ridge, by the Roof Yarn | Climb barrel, crates, ridge | **Bird.** Brown, orange chest, bouncy hops. Sings three notes | Robins are one of the first birds to sing in the morning. |
| 8 | **Hedgehog** | Real | ★ | Curled up under a campfire log seat | Sit on the log: it uncurls | **Round** with a spiky back. Sniffs, little snort | A baby hedgehog is called a hoglet! |
| 9 | **Barn Owl** | Real | ★★ | A hollow in the oak trunk, between the two lanterns (a feather there by day) | 🌙 Climb the oak at night | **Bird.** White heart-shaped face, golden back. Turns its head right round to look at her | Owls can turn their heads round to look over their backs. |
| 10 | **Frog** | Real | ★ | On the middle stepping stone to the Sea Rock | Hop the stones: it hops ahead to the rock | **Round.** Green, wide smile, throat puffs out: ribbit | Frogs don't drink with their mouths. They soak up water through their skin. |
| 11 | **Baku** | Legend | ★★★ | Under her bed in the cottage | Take a nap in the bed: when she wakes, it's munching a grey dream-cloud | **Quad.** Soft grey-lilac tapir with a white saddle, short trunk, star freckles. Slurps the cloud, purrs | In old stories from Japan, the baku eats bad dreams, so you can sleep tight. |
| 100 | **Phoenix** | Legend | ★★★★ | The campfire, then the treehouse deck | Quest: **The 100th friend** (below) | **Bird** with flame ribbons for a tail (`magic_ribbon.gdshader`), scarlet and gold, glowing | In old stories, the phoenix is a fire bird that is born again from its own ashes. |

### Beach Bay (10)

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 12 | **Hermit Crab** | Real | ★ | On the landing beach | Walk up. It hides in its shell, then peeks out: the island's hello | **Shell.** Pink spiral shell, red legs, stalk eyes. Swaps into a bigger, stripy shell | A hermit crab borrows an empty shell, and moves to a bigger one when it grows. |
| 13 | **Sea Turtle Hatchlings** | Real | ★★ | A sandy nest (**new**: a mound with eggshell bits) behind the beach trampoline | 🌙 At night three hatchlings dig out and scurry to the sea | Three tiny **Shell**s, flippers paddling. They wave a flipper at the water's edge | Baby sea turtles dig out of their sandy nest at night and scurry to the sea. |
| 14 | **Pelican** | Real | ★ | On a rock at the foot of the lighthouse | Walk to the lighthouse | **Bird**, big and white, huge orange pouch. Gulps, shows her a fish, burps | A pelican's beak has a stretchy pouch that can hold more than its tummy can. |
| 15 | **Octopus** | Real | ★★ | A tide pool at the foot of the sea-stack mini climb, looking just like a rock | Get close, or meow: it flashes from grey to orange | **Tentacle.** Eight curly arms, colour shifts in the shader. Waves four arms at once | An octopus has three hearts, and it can change colour in the blink of an eye. |
| 16 | **Coconut Crab** | Real | ★★ | On top of the palm mini climb, by the Golden Yarn | Climb the palm | **Shell** crab, blue-purple, big claws. Drums on a coconut | Coconut crabs are the biggest crabs that live on land, and they can climb trees. |
| 17 | **Sandpiper** | Real | ★ | Running with the waves on the far shore | Run along the shore: it stops by a rock and lets her near | **Bird**, small, grey and white, legs a blur | Sandpipers run after each wave to snap up tiny animals in the wet sand. |
| 18 | **Pufferfish** | Real | ★ | The splash pool at the bottom of the water slide | Ride the water slide: it puffs up when she splashes in | **Round** fish, yellow with brown spots. Puffs into a spiky ball, then sinks down with a raspberry noise | A pufferfish gulps lots of water to blow up into a big spiky ball. |
| 19 | **Merkitten** | Wonder | ★★★ | On a rock in the sea behind the sandcastle | 🌅 Swim or ride out at sunset | **Kitten** (a cream calico `NpcKitten`) with a turquoise mermaid tail hung on her hips bone. Flicks her tail, purrs bubbles, sings one note | Only on Whisker Isles: merkittens purr bubbles instead of purrs. |
| 20 | **Kappa** | Legend | ★★ | In the shade under the water slide tower, holding a cucumber | Do the **wave** emote: it bows back, and the water in the dish on its head sparkles | **Upright**, small. Green, a turtle shell on its back, a little dish of water on its head, a big smile | In stories from Japan, the kappa is a little river creature who loves cucumbers. Bow to it, and it bows back! |
| 21 | **Sphinx** | Legend | ★★★★ | Asleep as a sand statue in a niche on the back of the sandcastle | Quest: **The Sphinx's riddle** (below) | **Quad** lion-cat, sandy gold, blue-and-gold striped headdress, lies like the statue. Wakes with a big cat stretch | Long ago in Egypt, people carved a giant sphinx: a lion lying down, as big as a building. |

### Mushroom Forest (10)

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 22 | **Fawn** | Real | ★ | Lying in the ferns by the path from the landing | ☀️ Walk up: it stands on wobbly legs | **Quad.** Tan with white spots, big ears. Nuzzles her | A fawn's white spots look like sunlight on the forest floor, so it can hide. |
| 23 | **Firefly** | Real | ★ | Over the dirt path, a cloud of them | 🌙 The brightest one leads her ten metres to its friends | **Bug** with a glowing tail (emission, not a light). Blinks in rhythm | Fireflies glow to say hello to each other, and their light never gets hot. |
| 24 | **White Stag** | Legend | ★★★ | A misty glade at the back of the island, under the biggest shelf-fungus tree | 🌅 It steps back twice, shy, then lets her come close | **Quad**, tall, pure white, golden antlers that glow at sunset | In old stories from Britain, a white stag appears when an adventure is about to begin. |
| 25 | **Woodpecker** | Real | ★ | On a shelf-fungus tree, at jump height | Follow the tap-tap-tap (heard from 25 m) | **Bird.** Black and white, red cap. Its head taps fast (shader wiggle) | Woodpeckers can tap on a tree up to 20 times a second. |
| 26 | **Mole** | Real | ★ | Molehills round the two bounce caps | Bounce on a cap: the thump pops it out of the nearest hill | **Round.** Velvet black, pink nose, big pink shovel paws. Blinks, sneezes out dirt | Moles have big shovel paws for digging. They can hardly see, but they feel everything with their nose. |
| 27 | **Cù Sìth** | Legend | ★★ | A hollow under the giant toadstool's roots | Meow: it barks three times. Follow the barks | **Quad.** A big, shaggy, mint-green dog with a curly tail. Wags its whole body | In old Scottish stories, the cù sìth is a big, shaggy, green fairy dog. |
| 28 | **Cait Sìth** | Legend | ★★★ | In a fairy ring (**new**: a circle of little white mushrooms) in a clearing | 🌙 Stand in the ring at night and meow: she meows back and appears in green sparkles | **Kitten**: a big black cat (an `NpcKitten` in `kittens/npc/`, size 1.3) with a white star on her chest and glowing green eyes | In old Scottish stories, the cait sìth is a big black fairy cat with a white spot on her chest. |
| 29 | **Tanuki** | Real | ★★ | One of the mushrooms by the vine swings is a tanuki with a leaf on its head | Find the mushroom that wobbles and giggles, and walk into it: puff! | **Quad**, round, brown with a dark mask. Pats its tummy, laughs | Tanuki are real wild dogs from Japan that look a bit like raccoons. |
| 30 | **Dormouse** | Real | ★★ | Asleep in a glowing shelf fungus on the main climb (Zzz bubbles) | Meow next to it: it yawns, waves, falls asleep again | **Round**, golden, huge black eyes, fluffy tail wrapped round it | Dormice can sleep for more than half the year! |
| 31 | **Kitsune** | Legend | ★★★★ | The frilly ring deck under the toadstool cap | Quest: **Fox-fire** (below) | **Quad.** White-gold fox, nine tails tipped with blue flame (`magic_ribbon.gdshader`), red markings. Bows, fans its tails like a flower | In Japanese stories, a fox grows a new tail every hundred years. The wisest have nine! |

### Candy Clouds (9): the Wonder island

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 32 | **Honeybee** | Real | ★ | Round the flowers at the foot of a lollipop mini climb (it thinks the lollipops are flowers) | ☀️ Follow the buzz | **Bug.** Fuzzy yellow and black, wings a blur. Does its wiggle dance | Bees do a wiggly dance to tell their friends where the best flowers are. |
| 33 | **Sugar Glider** | Real | ★★ | Glides between the candy-cane beams on the cake climb | Climb to the cookie ledge after the candy canes: it lands there | **Quad**, tiny, grey with a black stripe, huge eyes, a stretchy cape of skin. Glides a loop round her | Sugar gliders glide from tree to tree on stretchy skin, like a cape. |
| 34 | **Marshmallow Sheep** | Wonder | ★ | Three of them on a cloud ride near the edge of the island | Ride the cloud | **Round**, puffy white marshmallow wool, faces in pink, mint and lemon. They baa in harmony | Only on Whisker Isles: marshmallow sheep grow the softest, sweetest wool. |
| 35 | **Jelly Bear** | Wonder | ★ | On top of a gumdrop next to the jelly trampoline | Bounce high on the trampoline to reach it | **Round**, see-through red jelly (`outfit_translucent.gdshader`). Wobbles and giggles | Only on Whisker Isles: jelly bears wobble when they giggle. |
| 36 | **Ant** | Real | ★ | A line of ants carrying sprinkles from the cake to an anthill by the roundabout | Follow the line to the anthill | Eight tiny **Bug**s (one MultiMesh) and a leader with a giant sprinkle, who waves | An ant can carry something much heavier than itself. |
| 37 | **Cotton-top Tamarin** | Real | ★★ | On the railing at the top of the rainbow slide | Climb up to the top of the slide | **Upright**, tiny monkey with a fluffy white crest. Scratches its head, chirps | Cotton-top tamarins are tiny monkeys with fluffy white hair, like cotton candy. |
| 38 | **Panther Chameleon** | Real | ★★ | On the rainbow slide's wall, the same colour as its stripe | Slide down: halfway she passes it and it changes colour to say hi (8 m radius while sliding) | **Long**, curly tail, cone eyes that swivel on their own, stripes that shift colour | Chameleons change colour to show how they feel, and each eye can look a different way. |
| 39 | **Gummy Worm** | Wonder | ★ | In a hole in a cookie ledge on the cake climb | Land on that ledge: it pops up | **Long**, see-through, two colours. Ties itself in a bow | Only on Whisker Isles: gummy worms tie themselves in a bow when they're happy. |
| 40 | **Cloud Whale** | Wonder | ★★★★ | Swimming slowly round Candy Clouds, high in the sky (seen from Home Meadow too) | Quest: **Ride the cloud whale** (below) | **Fish**, huge (30 m), made of cloud puffs, pink-lilac belly, star freckles. Slow wave of its tail, a rainbow from its blowhole | Only on Whisker Isles: cloud whales swim in the sky and sing up rainbows. Real blue whales are the biggest animals that ever lived! |

### Snowy Peaks (10)

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 41 | **Penguin** | Real | ★ | At the top of the sled run | Do the sled run: it belly-slides beside her and waits at the bottom | **Upright**, black and white, orange beak and feet. Belly-slide pose, flipper wave | Penguins can't fly in the air, but they "fly" through the water with their flippers. |
| 42 | **Arctic Fox** | Real | ★★ | In a snowdrift by the cocoa cabin: only two eyes and a black nose show | Walk up: it pops out | **Quad**, white and fluffy, small ears. Dives nose-first into the snow | Arctic foxes are white in winter and brown in summer, to hide in the snow and the rocks. |
| 43 | **Snowy Owl** | Real | ★★ | On the lookout ring by the summit | ☀️ Climb to the lookout | **Bird**, white with black flecks, yellow eyes. Blinks slowly | Snowy owls hunt in the daytime too, not just at night. |
| 44 | **Snow Leopard** | Real | ★★★ | On an ice ledge below the summit deck, tail wrapped round its nose | Glide down from the summit, or fly | **Quad**, a cat cousin: pale grey with dark rosettes, a very long fluffy tail. Yawns and stretches just like her | Snow leopards wrap their long fluffy tails round their faces, like a scarf. |
| 45 | **Red Panda** | Real | ★★ | Curled up high in a snowy pine by the cocoa campfire | Meow: it climbs down to a low branch | **Quad.** Rusty red, white face, stripy tail | Red pandas sleep up in the trees, with their bushy tails as a blanket. |
| 46 | **Mountain Goat** | Real | ★ | On top of the ice-column mini climb | Climb it | **Quad**, white and shaggy, beard, little black horns. Hops, bleats | Mountain goats have grippy hooves, so they can climb cliffs that look too steep. |
| 47 | **Seal Pup** | Real | ★ | On an ice floe just off the landing beach | Hop across the floes, or ride over | **Round**, white and fluffy, big black eyes. Wiggles, rolls over | Baby harp seals are born with fluffy white fur that keeps them warm on the ice. |
| 48 | **Ratatoskr** | Legend | ★★ | Running up and down the tallest pine by the lighthouse, chattering | Meow under the pine: he runs down with a letter. (After that, he brings a hint every time: section 5) | **Quad**, a silver-blue squirrel with a tiny satchel | In old Norse stories, Ratatoskr is a squirrel who runs up and down a giant tree, carrying messages. |
| 49 | **Wolpertinger** | Legend | ★★★ | On the roof of the cocoa cabin | 🌙 Sit at the cocoa fire at night: it hops down to warm up | **Quad** bunny with little antlers and small feathered wings. Flaps, hops | In stories from the mountains of Germany, the wolpertinger is a bunny with little antlers and wings. |
| 50 | **Yeti** | Legend | ★★★★ | A snow cave behind an icicle curtain (**new**) on the back of the mountain | Quest: **Big footprints** (below) | **Upright**, a big round fluffy white cub with a blue face and mitten hands. Claps | In the Himalaya mountains, people tell stories about the yeti, a big furry snow creature. |

### Wizard's Tower (9)

The tower re-rolls, so nothing inside sits on a platform. Each floor's critter lives on that
floor's **lantern balcony**, which every layout has. `ClimbPath.regenerate()` keeps a
"critter perch" spot on each balcony free, and the critter is placed there after a re-roll.

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 51 | **Potion Slime** | Wonder | ★ | Potion Lab balcony (floor 2), sipping from a bottle | Climb to floor 2. It's a new colour on every tower | **Round**, see-through jelly with two dot eyes. Bubbles, changes colour | Only on Whisker Isles: a potion slime turns the colour of the last potion it sipped. |
| 52 | **Raven** | Real | ★ | On the cannon on the tower's beach | Walk up: it copies her meow, in her own voice | **Bird**, glossy blue-black, shiny eye. Hops, tilts its head | Ravens are super clever. They can solve puzzles and copy sounds, even words! |
| 53 | **Fruit Bat** | Real | ★ | Crystal Cave balcony (floor 3), hanging upside down, wrapped in its wings | Climb to floor 3: it unwraps and flaps | **Round** body, leathery **bat wings**, a little fox face | Bats are the only mammals that can really fly. Fruit bats help new trees grow by spreading seeds. |
| 54 | **Fire Salamander** | Real | ★★ | Under the stone steps by the tower's front door | 🌙 It comes out at night, when it's cool and damp | **Long**, shiny black with bright yellow blotches. Slow crawl, slow blink | Long ago people thought salamanders lived in fire. Really, they love cool, damp places. |
| 55 | **Clockwork Mouse** | Wonder | ★★ | Clock Room balcony (floor 5) | When the clock bongs (every 30 s), it runs up the clock face. Be there to see it | **Quad**, a tiny brass mouse with gear ears and a wind-up key that turns | Hickory, dickory, dock, the mouse ran up the clock! This one is wound up with a little key. |
| 56 | **Bookworm** | Wonder | ★ | Library balcony (floor 1), poking out of a book | Climb to floor 1 | **Long**, green, round glasses. Reads, turns a page | Only on Whisker Isles: bookworms nibble words, and that's why they're so clever. |
| 57 | **Moon Rabbit** | Legend | ★★★ | Star Room balcony (floor 4) | 🌙 At night the painted moon glows and the rabbit hops out of it | **Quad**, a glowing white rabbit with a little bowl and stick. Pounds sparkles | In stories from China, Japan and Korea, a rabbit lives on the moon. Look for its shape on the next full moon! |
| 58 | **Glowworm** | Real | ★★ | Crystal Cave balcony (floor 3): threads of light hanging from the crystals | Climb to floor 3 and look up | **Bug**, tiny, on glowing threads that sway | In New Zealand, glowworms light up whole cave ceilings like stars. |
| 59 | **Baby Dragon** | Legend | ★★★★ | A nest (**new**) on the top balcony, by the top portal | Quest: **The dragon egg** (below) | **Quad** with **bat wings**: chubby, mint green, lilac belly, nub horns. Sneezes sparkly smoke | Dragons are in stories all round the world. In Europe they breathe fire; in China they bring the rain. |

### Fairy Ballet Isle (9)

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 60 | **Swan** | Real | ★ | A heart-shaped pond (**new**) by the dance stage | Walk to the pond: it glides over and bows | **Bird**, white, orange beak, S-shaped neck | One of the most famous ballets in the world, Swan Lake, is all about swans. |
| 61 | **Flamingo** | Real | ★ | By the carousel, on one leg like a ballerina | Walk up: it does a twirl | **Bird**, pink, long legs. One-leg stand, twirl | Flamingos are pink because of the pink shrimp and plants they eat. |
| 62 | **Blue Morpho** | Real | ★ | Resting on a tutu-flower bouncer, wings shut (brown) | Bounce on it: it flies up, shows its blue, lands on her head | **Bug**, big wings: brown outside, bright blue inside | Butterflies taste with their feet! |
| 63 | **Hummingbird** | Real | ★★ | By the rose-petal pads on the music box climb, near the first lantern | Climb | **Bird**, tiny, emerald with a ruby throat, wings a blur. Zips backwards | Hummingbirds can fly backwards, and their wings hum because they beat so fast. |
| 64 | **Peacock** | Real | ★★ | By the dance stage | Do the **Happy Dance** emote (or dance on the stage): it fans its tail and dances too | **Bird**, blue, a huge tail fan with "eyes" that opens | A peacock fans out its tail to show off its shiny feather eyes. |
| 65 | **Nightingale** | Real | ★★★ | On top of the music box, next to Prima | 🌙 Follow the song at night; climb or fly | **Bird**, small and plain brown. Music notes float up while it sings | Nightingales are plain little brown birds with one of the most beautiful songs, and they sing at night. |
| 66 | **Unicorn Foal** | Legend | ★★★ | One of the carousel horses is real | 🌅 Ride the carousel at sunset: it hops off and trots beside her | **Quad**, white foal, pastel mane, pearly spiral horn, stubby legs. (Not Kittycorn: a horse, and a baby) | In old stories, a unicorn's horn could make water clean. |
| 67 | **Dragonfly** | Real | ★ | Darting over the heart pond | Sit by the pond (**sit** emote): it lands on a lily pad next to her | **Bug**, long body, four clear wings, shiny blue-green | Dragonflies were flying around before the dinosaurs. |
| 68 | **Firebird** | Legend | ★★★★ | Swoops down from the music box | Quest: **The Firebird's dance** (below) | **Bird**, big, flame red and gold, long glowing tail streamers (`magic_ribbon.gdshader`), a crest | The Firebird comes from Russian fairy tales. Its feathers glow so bright they light up a dark room. |

### Jungle Forest (11)

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 69 | **Toucan** | Real | ★ | On the first bamboo balcony of the temple climb | Climb | **Bird**, black, huge rainbow beak. Tosses a berry and catches it | A toucan's giant beak is very light, because inside it's full of tiny air pockets. |
| 70 | **Red-eyed Tree Frog** | Real | ★ | Asleep on a big leaf, green on green, eyes shut | Walk close: its big red eyes pop open | **Round**, lime green, blue stripes on its sides, orange toes | Red-eyed tree frogs sleep with their eyes shut, then pop them open to surprise anyone sneaking up. |
| 71 | **Sloth** | Real | ★★ | Hanging under the zip line, halfway down | Ride the zip line: she passes it (8 m radius while zipping) | **Upright**, hanging, greenish fur, a slow-motion wave and a big smile | Sloths move so slowly that tiny green plants grow in their fur. |
| 72 | **Spider Monkey** | Real | ★ | In the vine swings | Swing on a vine: it swings next to her | **Upright**, long arms and legs, curly tail. Hangs by its tail, waves | Spider monkeys use their tails like an extra hand. |
| 73 | **Jaguar** | Real | ★★★ | Napping on a sunny ledge high on the temple's back wall | Glide over from the zip line's start, or fly | **Quad**, a cat cousin: golden with rosettes, stocky. Rolls over when she does the **roll** emote | Jaguars love the water and are great swimmers. Not every cat does! |
| 74 | **Scarlet Macaw** | Real | ★ | In the giant tree on the top shrine, by the chest | Reach the top | **Bird**, red, yellow and blue, long tail. Climbs beak-first, squawks "hello" | Macaws use their beak like a third foot when they climb. |
| 75 | **Okapi** | Real | ★★ | In the thick ferns behind the temple: only its stripy legs show | Walk round the back | **Quad**, chocolate body, zebra-striped legs, giraffe face. Licks its own ear | The okapi has zebra stripes on its legs, but its closest cousin is the giraffe. |
| 76 | **Elephant Calf** | Real | ★★ | A mud pool (**new**) near the landing beach | Walk up: it gives her a trunk shower (sparkles) | **Quad**, chunky and grey, big flapping ears, curly trunk | Elephants use their trunks to drink, smell, pick things up and give hugs. |
| 77 | **Shisa** | Legend | ★★ | Two stone statues at the foot of the temple stairs (they count as one) | Meow at each: stone turns to colour and they wag their tails | Two **Quad** lion-dogs, curly manes, orange-red; one mouth open, one closed | In Okinawa, Japan, pairs of shisa lion-dogs guard rooftops and gates: one with its mouth open, one with it closed. |
| 78 | **Pangolin** | Real | ★★★ | Under the temple's lowest step, rolled up like a big pine cone | Sit (or **purr**) next to it, quietly: it unrolls | **Round**, covered in golden-brown overlapping scales, long tail. Unrolls slowly, sniffs | Pangolins are covered in scales and roll up into a ball when they're scared. |
| 79 | **Qilin** | Legend | ★★★★ | Wherever she lands from the zip line, at sunset | Quest: **Where the qilin walks** (below) | **Quad**, deer-like with green-gold scales, a flowing mane, soft antlers, glowing hooves | In old Chinese stories, the qilin walks so gently that it doesn't even bend the grass. |

### Sky Castle (8): only after 20 Golden Yarn

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 80 | **Golden Hen** | Legend | ★★★ | A straw nest (**new**) on a golden-beam balcony halfway up the keep | Sit next to it: it lays a golden egg that pops into 10 fish coins (once per visit) | **Bird**, a hen with golden feathers and a red comb. Clucks proudly | In the fairy tale Jack and the Beanstalk, a giant's castle in the clouds has a hen that lays golden eggs. |
| 81 | **Griffin** | Legend | ★★★ | Sitting like a statue at the foot of the keep | Once she has opened the Sky Castle chest (and has the crown), it bows and comes alive | **Quad**: eagle at the front (beak, feathered head, talons), lion at the back, folded wings, golden tan. Bows, spreads its wings | A griffin is half eagle and half lion. In old stories, griffins guarded gold. |
| 82 | **Raijū** | Legend | ★★★ | Asleep inside the one grey cloud among the cloud bouncers | Bounce on the grey cloud: it zaps awake with harmless sparkle lightning | **Quad**, a small blue-white weasel-cat with a lightning-bolt tail. Crackles, ears up | In Japanese stories, Raijū is a creature made of lightning that rides the storm clouds. |
| 83 | **Golden Eagle** | Real | ★★ | On the very edge of the floating rock, looking out | Walk out to the edge (a fall here only sparkles her back) | **Bird**, big, brown with a golden neck, hooked beak. Spreads its wings | Eagles can spot a rabbit from much, much farther away than people can see. |
| 84 | **Swift** | Real | ★★ | Zooming loops under the floating rock | Glide or fly off the edge: it zooms beside her | **Bird**, dark sickle wings, tiny body. Happy "screee" | Swifts can stay up in the sky for months without landing, even while they sleep. |
| 85 | **Cloud Puppy** | Wonder | ★ | Playing on the cloud pads by the landing | Walk up: it bounces round her, wagging | **Round**, a puffy cloud dog with a pale blue nose and wispy ears | Only on Whisker Isles: cloud puppies are made of cloud, so they're very soft and a little bit damp. |
| 86 | **Luna Moth** | Real | ★★ | Round the lamps on the keep | 🌙 At night, near any lamp on the climb | **Bug**, pale green wings with long swirly tails | Luna moths are pale green, with long swirly tails on their wings. |
| 87 | **Pegasus** | Legend | ★★★★ | Flying big loops high over the keep | Quest: **Fly with Pegasus** (below) | **Quad**, a white horse with big feathered wings, golden hooves, a cloud-puff mane | Pegasus is a white horse with wings, from old Greek stories. |

### Whisker Sea (12): found while riding a sea friend

Find radius about 6 m. Every one of them is shown on its island's side of the map, so the
sea page's hint chips show which island it's near.

| # | Critter | Kind | ★ | Hides | To find it | Look and moves | Fun fact (spoken) |
|---|---|---|---|---|---|---|---|
| 88 | **Sea Otter** | Real | ★ | Floating on its back in the kelp by Home Meadow's reef | Ride up to it | **Round**, brown, pale face, holding a shell. Taps the shell on its tummy | Sea otters hold paws while they sleep so they don't float away from each other. |
| 89 | **Puffin** | Real | ★ | A little rock (**new**) halfway between Home Meadow and Snowy Peaks | Ride up to the rock | **Bird**, black and white, stripy orange beak, orange feet. Waddles, holds up a fish | Puffins are called sea parrots because of their bright, stripy beaks. |
| 90 | **Manta Ray** | Real | ★★ | Circling the east sandbank (`Sandbank_1`) | Ride close: it leaps right over her | **Fish**, flat and diamond-shaped, white belly with dark spots | Every manta ray has its own pattern of spots on its tummy, like a fingerprint. |
| 91 | **Whale Shark** | Real | ★★★ | Cruising slowly between Jungle Forest and Sky Castle | Ride beside it for three seconds | **Fish**, huge (12 m), blue-grey with white spots, wide flat mouth, little fish following it | The whale shark is the biggest fish in the sea, but it only eats tiny, tiny food. |
| 92 | **Humpback Calf** | Real | ★★ | With its mum, near where the far whales spout | Meow near it: it sings back and leaps | **Fish**, big, long white flippers, bumpy head. A big splash | Humpback whales sing long songs that travel far across the ocean. |
| 93 | **Flying Fish** | Real | ★ | Anywhere in open water | Zoom (hold jump on a ride) for three seconds: a shoal leaps and glides beside her | **Fish**, small, silver-blue, big clear wing fins | Flying fish leap out of the water and glide on their big fins, like wings. |
| 94 | **Albatross** | Real | ★★ | Floating by the west sandbank (`Sandbank_2`) | 🌅 Ride up at sunset | **Bird**, white with very long dark wings. Bobs on the waves | Albatrosses have the longest wings of any bird, and can glide for hours without flapping. |
| 95 | **Nessie** | Legend | ★★★ | A misty cove (**new**) behind Snowy Peaks: only her humps show | 🌅 Ride into the cove at sunset: she lifts her head | **Long**: green, long neck, small head, three humps. Shy smile, ducks under | People in Scotland tell stories of Nessie, a shy creature who lives in a deep lake called Loch Ness. |
| 96 | **Hippocampus** | Legend | ★★★ | Galloping on the moonlight path on the sea near Fairy Ballet Isle | 🌙 Ride alongside it | **Fish** with a horse's front: horse head and front legs with fin hooves, a fish tail. Sea green and gold | In old Greek stories, the sea god's chariot was pulled by horses that had fish tails. |
| 97 | **Selkie** | Legend | ★★ | On the north-west sandbank (`Sandbank_0`), her silver coat shimmering | 🌙 Ride up close to the sandbank at night (the sandbanks are scenery: she can't stand on them) | **Round**, a grey seal whose coat sparkles like moonlight. Rolls, waves a flipper | In stories from Scotland and Ireland, selkies are seals who can take off their sealskin coats. |
| 98 | **Baby Kraken** | Legend | ★★★ | Deep water off the Wizard's Tower: one tentacle pokes up and waves | Ride close: it pops up and gives her a sparkly purple ink high five | **Tentacle**, purple-pink, big round eyes, curly arms | Sailors told stories of the kraken, a giant sea monster. The real giant squid is as long as a bus! |
| 99 | **Zaratan** | Legend | ★★★★ | A fourth sandbank with one palm tree, between Beach Bay and Mushroom Forest. It isn't on the map | Quest: **The island that wasn't there** (below) | **Shell**, enormous (20 m): sand, grass and a palm on its shell, kind old eyes | Old sailors' stories tell of a turtle so big that sailors landed on it, thinking it was an island! |

### The ten legendary quests

Each one is a few steps, each step saved as it's done. The hint chips show the **next** step.

| # | Quest | Steps | Reward |
|---|---|---|---|
| 21 | **The Sphinx's riddle** (Beach Bay) | 1. Walk up to the sand statue: a picture bubble shows three shells (pink, blue, gold). 2. Find the three glowing shells: under a beach-umbrella bouncer, at the lighthouse door, on top of the sea-stack mini climb. 3. Come back: the sand falls off and the Sphinx wakes with a stretch | **Sphinx Headdress** (hat) |
| 31 | **Fox-fire** (Mushroom Forest) | 🌙 1. A blue fox-fire floats by the landing. 2. Touch it and it zips to the next one: five in all, past the vine swings and up the lily leaves. Touched ones stay lit. 3. On the ring deck under the cap, the kitsune steps out of blue flame | **Fox Tails** (back) |
| 40 | **Ride the cloud whale** (Candy Clouds) | 1. See it in the sky (from anywhere). 2. 🌅 At sunset it swims low past the top of the cake. 3. Jump from the top deck onto the soft cloud on its back (a moving platform, like the leaves), or fly up to it with wings at any time. 4. It carries her once round the island and blows a rainbow | **Cloud Whale** ride skin |
| 50 | **Big footprints** (Snowy Peaks) | 1. Big footprints start at the landing. 2. They light up blue as she walks along them, up and round to the back of the mountain. 3. Behind the icicles a yeti cub is making a snow-kitten: tap the action button three times to add its head, ears and tail. The cub claps | **Yeti Mittens** (paws) |
| 59 | **The dragon egg** (Wizard's Tower) | 1. Climb to the top and pick a chest: a speckled egg is in the nest by the portal. 2. Every new tower she climbs, it gets a crack (three cracks show on the book card). 3. On the third climb it hatches and the baby dragon flies a loop round Merlin | **Dragon Wings** (back; they fly) |
| 68 | **The Firebird's dance** (Fairy Ballet Isle) | 🌅 1. A glowing feather lies on the dance stage. 2. Pick it up: the music box plays a new tune and Prima twirls. 3. Dance on the stage to the end: the Firebird swoops down, dances with her and perches on the stage | **Firebird Feather** (hat) |
| 79 | **Where the qilin walks** (Jungle Forest) | 🌅 1. Climb the temple at sunset. 2. Ride the zip line down: golden flowers bloom on the ground under her as she flies. 3. Where she lands, the qilin stands in the flowers and bows | **Flower Crown of the Qilin** (hat) |
| 87 | **Fly with Pegasus** (Sky Castle) | 1. Put on any wings. 2. Fly up beside Pegasus: it slows down, and they fly one loop together. 3. It lands in Kittycorn's garden. No wings? At sunset it lands on top of the rainbow slide for a moment | **Pegasus** sea friend skin (a winged white horse, for the seahorse ride) |
| 99 | **The island that wasn't there** (Whisker Sea) | 🌅 1. A small sandbank with one palm appears between Beach Bay and Mushroom Forest. 2. Land on it and meow three times. 3. The "island" yawns and lifts its head: it's a giant turtle. It gives her a slow ride round, then goes back to sleep (and is there every sunset after) | **Zaratan** ride: she can call it from the ride picker |
| 100 | **The 100th friend** (Home Meadow) | 1. Find the other 99. 2. 🌅 At sunset the campfire flares gold and a phoenix chick rises out of it. 3. It flies up and lands on the treehouse deck; climb or fly up to it | **Phoenix Wings** (back) and the gold book cover |

### Counts

| Place | Real | Legend | Wonder | ★ | ★★ | ★★★ | ★★★★ | Total |
|---|---|---|---|---|---|---|---|---|
| Home Meadow | 10 | 2 | 0 | 8 | 2 | 1 | 1 | 12 |
| Beach Bay | 7 | 2 | 1 | 4 | 4 | 1 | 1 | 10 |
| Mushroom Forest | 6 | 4 | 0 | 4 | 3 | 2 | 1 | 10 |
| Candy Clouds | 5 | 0 | 4 | 5 | 3 | 0 | 1 | 9 |
| Snowy Peaks | 7 | 3 | 0 | 3 | 4 | 2 | 1 | 10 |
| Wizard's Tower | 4 | 2 | 3 | 4 | 3 | 1 | 1 | 9 |
| Fairy Ballet Isle | 7 | 2 | 0 | 4 | 2 | 2 | 1 | 9 |
| Jungle Forest | 9 | 2 | 0 | 4 | 4 | 2 | 1 | 11 |
| Sky Castle | 3 | 4 | 1 | 1 | 3 | 3 | 1 | 8 |
| Whisker Sea | 7 | 5 | 0 | 3 | 4 | 4 | 1 | 12 |
| **All** | **65** | **26** | **9** | **40** | **32** | **18** | **10** | **100** |

What finding them asks of her (most need nothing but walking up):

| Needs | Critters |
|---|---|
| Day ☀️ | 3, 22, 32, 43 |
| Night 🌙 | 9, 13, 23, 28, 49, 54, 57, 65, 86, 96, 97 (and the Kitsune quest) |
| Sunset 🌅 | 19, 24, 66, 94, 95 (and the Cloud Whale, Firebird, Qilin, Zaratan and Phoenix quests) |
| Meow | 15 (or close), 27, 28, 30, 45, 48, 77, 92, 99 |
| An emote | 20 wave, 64 dance, 67 sit, 73 roll, 78 purr |
| An activity | 5 window seat, 8 log seat, 11 bed, 18 water slide, 26 bounce cap, 34 cloud ride, 35 trampoline, 38 rainbow slide, 41 sled run, 49 cocoa fire, 62 tutu bouncer, 66 carousel, 71 and 79 zip line, 72 vine swing, 80 sitting by the nest, 82 cloud bouncer |
| A climb | 4, 6, 7, 9, 16, 30, 33, 37, 39, 43, 46, 51, 53, 55, 56, 57, 58, 63, 65, 69, 74 |
| Glide or wings | 44, 73, 84 (glide); 65, 87 (wings help) |
| A sea friend | 19 and all of 88 to 99 |

---

## 7. Building them

No imported models, like everything else: every critter is built in code from a **kit**
(its body) and **parts**, with a few numbers and colours. One recipe per critter is a line of
data, not a script.

### Kits

| Kit | What it is | Moves | Critters |
|---|---|---|---|
| **Quad** | Four legs, a body, a neck and a head; snout length, leg length, body length | Walk, hop, sit, lie, stretch | 2, 4, 5, 11, 21, 22, 24, 27, 29, 31, 33, 42, 44, 45, 46, 48, 49, 55, 57, 59, 66, 73, 75, 76, 77, 79, 81, 82, 87 |
| **Bird** | Egg body, head, beak, folded or open wings, legs | Hop, peck, flap, fly a path, turn head | 3 (mum), 7, 9, 14, 17, 25, 43, 52, 60, 61, 63, 64, 65, 68, 69, 74, 80, 83, 84, 89, 94, 100 |
| **Bug** | Small segmented body, six thin legs, wing pairs | Crawl, flutter, hover | 1, 23, 32, 36, 58, 62, 67, 86 |
| **Round** | A chubby ball with stubby limbs: the cheapest and cutest | Bounce, wobble, roll, puff | 3 (ducklings), 8, 10, 18, 26, 30, 34, 35, 47, 51, 53, 70, 78, 85, 88, 97 |
| **Shell** | A dome or spiral shell with a head and legs under it | Peek in and out, crawl, paddle | 6, 12, 13, 16, 99 |
| **Long** | A chain of segments: snakes, worms, lizards, Nessie | Slither, curl, lift its head | 38, 39, 54, 56, 95 |
| **Fish** | A tapered body with fins; also rays and whales | Swim (the `fish_swim.gdshader` wave), leap, glide | 40, 90, 91, 92, 93, 96 |
| **Upright** | Sits or stands on its back legs, with arms | Wave, clap, hang, climb | 20, 37, 41, 50, 71, 72 |
| **Tentacle** | A head with curly arms | Curl, wave, colour flash | 15, 98 |
| **Kitten** | The game's own cat, as an `NpcKitten` with a `.tres` in `kittens/npc/` | Everything a cat does | 19, 28 |

### Parts

Ears (pointy, round, long and floppy, tufted), tails (fluffy, thin, curly, bolt, fin, fan,
flame ribbon), wings (folded feather, open feather, bat, clear bug, butterfly, cape of skin),
horns (spiral, antlers, goat, nubs), and extras (spiral shell, dome shell, mane, trunk,
beaks, crest, pouch, satchel, wind-up key, a dish on the head, nine tails). Patterns (spots,
stripes, rosettes, scales) are painted as vertex colours, the same way as the kittens'
coats, so they cost nothing.

### How they move

- **One shader, `critter.gdshader`,** built on `stylized_world.gdshaderinc` so they match the
  world's look. Each vertex knows its part (head, tail, wing left, wing right, legs) from a
  value baked into its vertex colour's alpha, and the shader sways each part: tail wag, wing
  flap, head bob, breathing. Per-critter speed and size come from `instance uniform`s, so
  every critter of a kit shares one material.
- **The critter itself** (hop, walk a little path, fly a loop) is moved in `_process`, so it
  sets `physics_interpolation_mode = OFF` in `_ready()`.
- **Far away it sleeps:** past 40 m it stops moving; past 60 m it isn't drawn
  (`visibility_range_end`).

### Their fluff

Furry and feathered critters are covered in shell fur, like the kittens
(`critter_fur.gdshader`, six layers through `next_pass`). `CritterKit.pile()` gives thick
shapes long fur and thin ones none, `face()` keeps the eyes and mouth clear, and `fuzz`
makes a species woollier or sleeker. A marking has to lie on top of it: `patch()` does that
by itself, anything else drawn on a furry shape needs `lift()`.

Only critters near the camera have the layers (`Critter._groom()`). The hairs get shorter
with the distance first, so the change can't be seen.

### What they cost (Galaxy Tab S9)

| | Vertices | Built in |
|---|---|---|
| A ★ or ★★ critter | at most 1,500 | under 3 ms |
| A ★★★ critter | at most 2,500 | under 5 ms |
| A legendary | at most 5,000 | under 10 ms |
| For comparison: an ordinary cat | 7,400 | 20 ms |

At most 12 critters on one island, so a whole island's critters cost less than two cats.
They are built on the worker thread in `Island.prepare()` with the rest of the island
(`prebuilt` and `build()`, like `KittycornGarden`), never in one frame on arrival.

---

## 8. Code plan

| File | What it does |
|---|---|
| `world/critters/critter_catalog.gd` | `class_name CritterCatalog`. All 100 as data: id, number, name, kind, rarity, place, kit, parts, colours, size, condition, hint chips, spoken hint and fun fact |
| `world/critters/critter_kit.gd` | `CritterKit`: builds one critter's mesh from its kit and parts with `MeshKit`. Safe on a worker thread |
| `world/critters/critter.gd` | `class_name Critter extends Interactable`: the call, the tell, the reveal, the find check, petting. `@export var critter_id` |
| `world/critters/critter_quest.gd` | Small step machines for the ten legendaries, saving each step |
| `world/critters/critter.gdshader` | The part-sway shader |
| `world/ui/critter_book_ui.gd` | The Critter Book (section 2) |
| `world/game_state.gd` | `critters` (id → time found) and `critter_steps` (quest id → step), both saved and loaded (an old save has neither: start empty). Signal `critter_found(id)`, `find_critter(id)`, `critter_count(place, kind)` |
| `world/player/hud.gd`, `touch_controls.gd` | The dock button with its count badge, the C key, the "NEW!" pop. Easy Mode warmth |
| `world/ui/world_map_ui.gd` | Paw counters on the pins; Y flips to the book |
| `world/player/kitten_player.gd` | The meow tells `Critter`s within 30 m (a group call, `critters`) |
| `world/islands/*.tscn`, `world/home_meadow.tscn` | One `Critter` node per critter, directly under the island's root, with `metadata/snap = true` where it stands on the ground |
| `world/climb/climb_path.gd` | Keeps a critter perch free on each Wizard's Tower lantern balcony |

Things to remember (from `.claude/skills/add-character`):

- **Add to the end** of `Interactable.Icon` if a new icon is needed (numbers are saved).
- **Pictures:** `UiPictures.bake_all()` bakes every critter's photo and silhouette, and
  `tools/bake_pictures.sh` re-makes the picture book. `--picturemiss` lists what's missing.
- **Nothing half in the ground,** nothing in front of a landmark's view, nothing on a climb
  pad: check with `--groundscan` and `--overlapscan`.
- **No class from `tools/` or `docs/`** in game code (the Android export leaves them out).
- Look at every critter **by day, at sunset and at night** (`--sunset`, `--night`): the sky's
  blue shade darkens pastel colours.

### Tests

| Flag | What it checks |
|---|---|
| `--crittertest[=place]` | (Built, with `--fresh`.) Nothing is found just standing at the start. Then for each place: every critter is there, the tower ones wait for their floor, and each is met the way a child would (wrong time first: it stays asleep; then its tokens, then sit, nap, play on the slide / swing / roundabout / trampoline, meow, emote or a dolphin ride), found once, counted once on a second visit. Then all 100, the Keeper badge, the save round trip and the book's tiles, cards and filter. 134 checks |
| `--critterscan[=place]` | (Built.) Every spot: on something solid (or at sea / in the sky), not inside anything, not on a moving or crumbling platform, at least 0.9 m from the next critter; every quest token over something |
| `--critterquest=ID` | (Not built: `--crittertest` lights the tokens by standing her on them instead) |
| `--critterbook[=place\|critter:id]` | (Built.) Opens the book, a place page or a critter's page, for screenshots |
| `--critters=N` (with `--fresh`) | (Built.) Starts with N found (the same N every time; the first three show NEW!), and marks their places visited. `--critters=100` for the full book |
| `--allcritters` (with `--fresh`) | (Built.) Every critter found (never saved), for looking at the full book |
| `--critterpop=ID` | (Built.) Finds that critter after a moment, for screenshots of the pop (`--shot=PATH --popshot=SECONDS` takes the shot that long after) |

Plus, as for any change: `check_scripts`, `--groundscan`, `--overlapscan`, `--strolltest`,
`--menutaptest`, `--controllertest`, and `--island=ID --bot --quit` for every island with
critters on it. Always with `--fixed-fps 60`. And a **film** of each legendary, looked at:
tests don't see ugly.

---

## 9. Order of work

| Phase | What | Critters |
|---|---|---|
| **1** | Save data, `CritterCatalog` (all 100 entries), `Critter`, the Quad, Bird, Bug, Round and Shell kits, meow sonar, the Critter Book and the dock button, map counters, milestones 1 to 10, `--crittertest`, `--critterscan` | Home Meadow: #1 to #11 |
| **2** | The Long, Fish, Upright, Tentacle and Kitten kits; new bits (fairy ring, turtle nest, snow cave, icicles); the Sphinx, Kitsune, Cloud Whale and Yeti quests; milestones 20 and 30 | Beach Bay, Mushroom Forest, Candy Clouds, Snowy Peaks: #12 to #50 |
| **3** | Tower perches; the heart pond, mud pool and Sky Castle nest; the Dragon, Firebird, Qilin and Pegasus quests; milestones 40 to 60 | Wizard's Tower, Fairy Ballet Isle, Jungle Forest, Sky Castle: #51 to #87 |
| **4** | Sea critters, the misty cove, the puffin rock, the Zaratan sandbank, the Phoenix; the buddy, the Critter Parade, milestones 75 to 100; spoken facts and hints | Whisker Sea and #100: #88 to #100 |

Each phase ends playable, tested, and with a fresh APK on `latest-dev` for the tablet.

---

## 10. Open questions

1. **Real, Legend, Wonder: 65 / 26 / 9.** More magic (fewer real animals) is easy: swap rows.
2. **Found by walking up, with no button.** The alternative is a camera button to press for
   the photo. Walking up is simpler for her age; a camera button is more "game".
3. **Where found critters live.** This plan keeps them where she found them (so islands feel
   alive) and adds the Critter Parade at 75. The alternative is a Critter Garden at Home
   Meadow that they all move into.
4. **Spoken facts and hints** need about 200 short voice lines (100 facts, 100 hints). They
   can be made with the voice tools used for the rest of the game, or left as text until
   phase 4.

---

## 11. As built

Where the build differs from the plan above, and what is still to do.

### Changed while building

- **Models** — `CritterModels` builds one animated model per Critter Book entry from
  the recipes in `world/critters/models/`. Each part keeps its own pivot and one
  mesh surface. `CritterKit` shares vertices around ellipsoids and bent tubes, so
  the eyes, paw shapes, feather layers and other details fit the existing budgets
  of 3,500 / 5,000 / 6,000 / 8,000 vertices by rarity, multiplied by group size.
  The deer, horses, mountain goat, okapi and qilin use `world/critters/hoofed.gd`.
  It joins elliptical sections to shape the chest, waist, legs and neck, with
  the head pivot behind the jaw. Keep all four soles at local Y = 0. Use
  `Hoofed.flank()` to place markings across the ribs and haunches.
- **Appearance** — `critter.gdshader` uses the first UV channel for the surface
  type and baked contact shading. The second carries local coordinates for
  eyes and flight feathers. Feather coordinates run across the vane in X and
  from 1 at the base to 2 at the tip in Y. Plain down uses zero for both.
  Vertex colours still hold markings and night glow. Keep the finish values
  in the shader in sync with `CritterKit.Finish`.
- **Pictures** — The book uses a saved portrait on the cards and a live model
  on the turntable. After changing an animal, run `bash tools/bake_pictures.sh`
  with `GODOT` set to the editor executable. The ten studio sheets in
  `docs/critter_sheets/` are generated with `tools/critter_sheet.tscn`.
- **Checks** — Run `godot --headless --script tools/test_critter_models.gd -- --fresh`
  to check mesh data, catalog sizes, budgets, animation pivots and saved portraits.
  Run `godot --headless --fixed-fps 60 -- --fresh --crittertest` to check discovery.
- **Shadows:** critters under a metre cast no real shadow (cheaper on the tablet). Each
  gets a soft dark patch on the ground instead (`critter_shadow.gdshader`, laid along the
  slope under it, fainter under one that hovers), so it doesn't look like it floats.
  Swimmers and critters in the water have none.
- **Screenshots:** `--critterview=ID` (with `--island=its place`, `--allcritters` for found,
  `--cv-angle=degrees`) stands her by one critter in its home, filmed from the side.
- **Where they hide** lives in `CritterSpots` as data (`"at": "near:Slide"`, `"climb:0.6"`,
  `"node:Cottage:x:y:z"`, `"shore:..."`, `"water:..."`, `"sky"`), placed by `Island` when it is built, instead
  of hand-placed nodes in every `.tscn`. Critters that come in a little group (sheep, ants,
  shisa) have a `"group"` size in the catalog.
- **Legendary quests** are one shared thing instead of ten step machines: glowing tokens
  (`CritterToken`: shells, fox-fire, paw prints, an egg, feathers, golden flowers, clouds) to
  touch, saved one by one, then sometimes one last thing to do by the legendary.
- **Wizard's Tower:** its climb is new every visit, so its critters move with it, and a
  critter on a floor the wizard hasn't conjured yet waits (hidden) till that floor appears.
- **Selkie:** the sandbanks are scenery she can't stand on, so the selkie is found by riding
  up close at night, not by stepping onto the sandbank.
- **"Play" near it** means the slide, a swing, riding or pushing the roundabout, the dance
  stage, or bouncing on a trampoline. A plain jump doesn't count.
- **Ladybug (#1)** sits a few steps from where she starts, so the first find is a little
  walk, not instant.
- **Reward items** are existing outfit items standing in for the planned ones (`CritterRewards`):
  5 cowboy hat, 10 goggles, 20 backpack, 30 lei, 40 butterfly wings, 50 frog hat,
  60 the seahorse ride, 75 a heart locket, 90 a monocle, 100 a halo. A whole place found
  gives 10 bonus coins and a toast. The three set badges and Keeper of the Isles are in.
- **The book's speaker button** plays the critter's own call; there are no spoken facts yet.
- **The found page** shows the fun fact and, under it, the hint pictures and where it was
  hiding.

### Not built yet

- The buddy (25), the "Hello, friends!" emote (50) and the Critter Parade (75).
- What the Binoculars and Golden Binoculars do (the sparkle outline) and Phoenix Wings: the
  milestones give stand-in items for now. No gold book cover at 100.
- Ratatoskr's letters (section 5, hint 4).
- Spoken facts and hints (the voice lines of open question 4).
- `--critterquest=ID` (see section 8's tests).
- A film of each legendary, looked at by a person.
