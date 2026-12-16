# 20. Testing and release

How a step is proved working and how a game goes live: a playtest through the Studio MCP, a clean console, pictures
at a phone size and a computer size, the five interface sizes made as custom devices (and removed after), two
players on one Mac, fake receipts, the `roblox-dev:roblox-reviewer` audit, and the release checklist (the place's
name, Roblox's content questions with digital purchases and paid random items declared, who can play), with a
publish only on the user's yes. Read it at the end of every build step, before the last pass, and before any
publish. Driving Studio itself (the MCP, the lock, syncing) is [02](02-studio-and-sync.md); fake receipts and save
tests are detailed in [05](05-saves-remotes-security.md).

## Rules (always)

**Done means seen working**

1. **Every step ends with one playtest of its main feature** through the Studio MCP, **a clean console**, and **one
   picture at a phone size and one at a computer size** of anything new on screen. Reading the code is not testing
   it.
2. **"Clean console" means nothing of ours.** Roblox's own known lines (the DataStore notice in Studio, a plugin's
   notice, a texture still "being generated" after an upload) are listed as known in `PROGRESS.md` and do not count.
   Any warning or error from the game's scripts does.
3. **Test only what matters, then move on.** One playtest of the step's main feature, not a sweep of every case and
   size, unless the step is about them. The deep checks (the five sizes, the audit, frame rate, memory) wait for the
   last pass. (The reference game's designer asked for exactly this after step 10, because testing took longer than
   building.) When the user asks for a step to be "perfect", play each feature all the way through and picture every
   new thing at both sizes (windows at all five).
4. **The user tests the finished game; sessions build.** No session takes over the user's screen or asks the user to
   do anything by hand. A session reports what it tested, what it did not, and pictures.
5. **Test switches go on Workspace during play only, custom devices are removed after, and neither is ever in the
   saved place.** Custom devices are kept on disk by Studio; one left behind is in every later session's list.
6. **Never test with a real purchase window.** Use a fake receipt ([05](05-saves-remotes-security.md)).
7. **Frame rate is never judged while Studio is behind other windows.** Roblox slows a background window; the
   numbers mean nothing.

**Release**

8. **Publishing asks, every time.** Ask in chat before each publish, and wait for a clear yes. Saving the place is
   fine without asking. `save_place` answering "NotNeeded" is not proof of a save: look for the new version number.
9. **Before the first publish:** the `roblox-dev:roblox-reviewer` audit of the server code, its real findings fixed,
   and the release checklist below gone through with the user.
10. **The user decides** the public name, who can play, every Robux product and price, the thumbnails and icon going
    live, anything public in words, and the use of any licensed song. Each is asked in chat first.

## The look (default, a reference overrides it)

The sizes every interface must fit:

| Size | Stands for | How to get it in Studio |
|---|---|---|
| 844 × 390 | a phone, landscape (the hardest) | custom device, `DeviceForm.Phone` (touch) |
| 1280 × 592 | a big phone or small tablet, and the kit's design canvas | custom device, `DeviceForm.Phone` (touch) |
| 1024 × 768 | an iPad, 4:3 | custom device; Studio makes it a touch device |
| 1920 × 1080 | a computer | the built-in `hd_1080` device (mouse) |
| 2560 × 1080 | an ultrawide computer | custom device, `DeviceForm.Desktop` (mouse) |

Every step: one phone picture (844 × 390) and one computer picture (1920 × 1080). The last pass: all five, for every
window and the HUD.

What a picture must show: nothing cut off, nothing overlapping, every button at least 44 real pixels on a touch
screen, text readable, and the thing the step added. Name pictures for the step and size
(`docs/shots/<step>/<thing>_844x390.png`).

## How to make it

### 1. A playtest through the Studio MCP

Check first that the connected Studio's place id matches `config/roblox.json` (never test in another game's place),
hold the Studio lock (`tools/studio_lock.sh`) for the whole batch, and sync with lint clean ([02](02-studio-and-sync.md)).

1. `start_stop_play` to start a play (Play, or Run for a server-only test).
2. Drive it. A player's own path is best: Roll Up Animals had a Studio-only test bot (Workspace `<PREFIX>_TestBot`,
   `true` for a perfect player, `"human"` for a human-like one that looks again every 0.45 s and turns at most 3.5
   radians a second) that played the whole loop by itself. Requests can be sent as a player through the server's
   real door with `ServerStorage.GAME_ActionAs:Fire(player, { kind = ... })`.
3. Read the game's state through attributes, interface text or the QA bridges (`GAME_Qa` on the client,
   `GAME_DataQA` and `GAME_RobuxQA` on the server). `execute_luau` runs in its own copy of every module (its own
   `require` cache), so requiring a game module from it reads a fresh copy, not the game's.
4. `screen_capture` for pictures. A picture lands 1.5 to 2 seconds after it is asked for, and it misses Roblox's own
   purchase box and every BillboardGui: check those by reading their properties instead.
5. `get_console_output`, and read every line.
6. Stop the play, remove every test switch and custom device, and only then `save_place`.

`execute_luau` times out on waits much over a minute: split a long test into calls, or let a switch run it and read
its result attribute later.

### 2. Custom devices for the sizes

During play, from `execute_luau`:

```lua
local svc = game:GetService("StudioDeviceSimulatorService")
local made = {}
for _, cfg in {
	{ Name = "T_844x390", Width = 844, Height = 390, PixelDensity = 96, DeviceForm = Enum.DeviceForm.Phone },
	{ Name = "T_1280x592", Width = 1280, Height = 592, PixelDensity = 96, DeviceForm = Enum.DeviceForm.Phone },
	{ Name = "T_1024x768", Width = 1024, Height = 768, PixelDensity = 96, DeviceForm = Enum.DeviceForm.Tablet },
	{ Name = "T_2560x1080", Width = 2560, Height = 1080, PixelDensity = 96, DeviceForm = Enum.DeviceForm.Desktop },
} do
	made[cfg.Name] = svc:CreateDeviceAsync(cfg) -- returns the device's id
end
svc:SetDeviceAsync(made.T_844x390)
svc:SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft)
-- ... take the picture, then the next size; svc:SetDeviceAsync("hd_1080") for 1920 x 1080 ...
for _, id in made do
	svc:RemoveDeviceAsync(id) -- always: Studio keeps custom devices on disk
end
```

A custom device is a touch device unless it is made with `DeviceForm = Enum.DeviceForm.Desktop`. The starter's
`Interface` also has a Studio-only switch, Workspace `GAME_TestSize`, for checking the kit's scaling at a size.

Under the phone emulator the test tool's clicks by instance path can land off (the safe-area insets): one aimed at a
44-pixel top-bar circle opened its neighbour. Check what a click would hit with the game's own hit test, or press
through the server door.

### 3. Two players on one Mac

`StudioTestService:ExecuteMultiplayerTestAsync(2, args)` starts a server and two clients. Use it for what other
players see (a held item over another player's head, an effect seen by a neighbour) and for anything two players
can race for (two players selling at once, both catching one prize). It needs memory: on an 8 GB Mac close Blender
first. Roll Up Animals' rule: never more than two Blender jobs across all sessions, never Blender during a Studio
batch.

### 4. Saves and purchases

On the stand-in store (test arguments `{ standIn = ... }`): a new save, a seeded save, a failed save, a held lock, a
close and a failed load, each as in [05](05-saves-remotes-security.md). A fake receipt (Workspace
`GAME_TestReceipt = "<key> <purchaseId>"`) sent twice grants once. A pass with `GAME_TestPass`. The creator owns
every pass, so the owner's own save never looks like a new player's: test on a test profile (the dev command
`profile <name>`, Studio only).

### 5. The audit

Before the first publish (and after any big change to the server), run the read-only reviewer over the server code:
the Agent tool with `subagent_type: "roblox-dev:roblox-reviewer"`, pointed at `src/server/Game/Systems/` and the
shared rules modules, asking for remote security, DataStore safety, memory and performance, and strict typing.
Check every finding against the code before fixing it (an auditor can be wrong), fix the real ones, show each fix
in a playtest, and list them in `PROGRESS.md`. Roll Up Animals' last-pass audit found eight real ones (section
"Mistakes" below).

### 6. The last pass

The step before release (Roll Up Animals' step 20):

- every window and the HUD at the five sizes;
- the tutorial on a fresh save, every line in order inside its time;
- the audit, its findings fixed;
- frame time and memory in the busiest moment (Roll Up Animals' stampede: about 4,700 animals on every screen,
  8.6 ms a frame in Studio, no memory growth over 30 minutes), with Studio in front;
- the console clean through a full loop;
- every test switch gone, every custom device removed, the place saved.

An older phone is the one test Studio cannot stand in for. Say so to the user before the publish.

### 7. The release checklist

Write it into `docs/FOR_THE_USER.md` and go through it with the user. Each line is the user's setting:

| Line | Where | What to settle |
|---|---|---|
| The place's name | Creator Hub > the place > Basic Settings, and `GameConfig.TITLE` | the user's name for it (the working title until then) |
| Roblox's content questions | Creator Hub > the experience > Audience > Maturity & Compliance (the content questionnaire) | answered truthfully; **Digital purchases: yes** (any pass or product); **Paid random items: yes** if any product changes a roll (luck boosts, server luck, spins); paid item trading only if a bought item can pass to another player. No real-money gambling, no cash rewards |
| Who can play | Creator Hub > Manage audience (opens only after a first publish) | public or not; the age route (below) |
| Server size | the place's settings | the number the game is built for (Roll Up Animals: 5 plots, so 5; the place had said 60) |
| Studio access to API services | Game Settings > Security | on or off; changes nothing for players |
| The owner's commands | `Dev` | the save-wiping and profile commands answer "studio only" live |
| The server review | this chapter, section 5 | done, findings fixed |
| Products and badges | `Products.luau`, `create_products.py` | all ids 0 until the user said yes to the list ([09](09-monetization.md)) |
| Thumbnails and icon | [13](13-store-art.md) | the user's yes before any goes live |
| Licensed music | [19](19-sound-and-music.md) | the user's yes |

**The questionnaire, as Fight for Animals answered it** (the reference: its rating came back Mild):

- App type Game; violence only as it really is in the game (none, for a game with no fighting).
- Setting Fantastical, style Childlike for bright block art; reactions Unrealistic; blood none.
- "Creatures behave like humans", "fierce sounds" and "real-world animals" are judgement calls: answer as the game is,
  and tell the user which calls you made.
- Gambling themes No (no casino pictures); Digital purchases Yes; Paid random items Yes when true.
- Users interact (Roblox's chat): Yes, with block, report, moderation and friends-only all Yes (Roblox's own tools).
- Roblox's questions (social hangout, free-form creation, sensitive issues, content from other experiences, AI,
  media sharing, autoplay feed): No for a game of this kind.
- Fill it in only when the user asks, and show every answer; it can be edited and sent again.

**Who can play.** A first public release reaches **ages 16 and over** only (Fight for Animals: "Game access Public,
Audience reach Ages 16+"). Younger players need either **100 highly engaged players** followed by a Roblox review,
or the **refundable Kids & Select fee of 1,000 Robux**. Both are the user's call; never pay anything.

### 8. Publishing, on the user's yes

1. Ask in chat: "Publish version N now?", with what it holds and what was not tested.
2. With the yes: hold the Studio lock, Edit mode (no playtest running), sync with lint clean, `save_place`, and see the
   new version number.
3. Publish from Studio's File > Publish (Fight for Animals did it through the app's menu without taking the screen).
   The Studio MCP's `save_place` never publishes. `tools/opencloud.py publish_place` can publish a place file, but
   needs the key's place-publishing scope; the reference games did not use it.
4. Studio then opens its "Manage audience" window, whose buttons cannot be pressed from outside; close it and use
   Creator Hub's page.
5. Write the published version in `PROGRESS.md`. Everything saved after it is **not live** until the next publish,
   which is asked for again. A product's price change is live at once, without a publish.
6. If a change must reach running servers (a timed event), the user restarts them from Creator Hub (Migrate To Latest
   Update).

### 9. After release: the page, the community, events and updates

Everything here is public: each post, event, rename and setting waits for the user's yes, and anything that costs
Robux is theirs to pay.

**The page.**

- The name and text go through Roblox's filter ("players help choose" was refused on another game). Search the name
  for clashes before release.
- Nothing misleading: no repeated keywords, no other game's names, and a scary game shows its real scares. The island
  horror game replaced paintings of realistic people with captures of its real blocky game before launch.
- The credits say which voices and pictures were made with AI tools; Roblox's terms ask for clear disclosure.
- No calls to outside advertising or measurement services: analytics are Roblox's own.
- A game with its own preset call-outs keeps them to 12 at most, filtered on the server, one a player every 10 s, no
  end punctuation, labelled as presets. Roblox moves presets to Quick Words (Creator Hub > Configure > Chat) by May
  2027: enter them there.

**The community** (Roblox's own group for the game):

- Making one costs 100 Robux; a rename costs 100 Robux and is allowed once every 90 days.
- The emblem is 512 × 512 and is judged at 48 px (a burning fist became an orange blob, a tower of crates a thin
  stick); the cover is 1440 × 456.
- The description promises only what the game has, with numbers from the config, kept up to date. A reward is never
  advertised before it is live in a published game.
- Roles: one for every member, a moderator (remove, lock and pin posts, nothing else) and a manager (announcements and
  analytics). No role ever gets publishing, money, DataStores or roles; the owner keeps those. A member's permissions
  add up across their roles. Block phrases such as "free robux", and use slow mode on forums.
- Announcements take a title of 120 characters, 1,000 of text, one picture (shown at 930 × 480) and a poll of up to
  4 answers. Only one draft is kept, and a saved draft came back without its text and picture: write and publish in
  one go, with "notify all members" off unless asked. Two useful posts a week is a start (Steal a Ride); never a
  placeholder, never "live" for something unfinished.
- **Moving the game into the community** (so its page says "By <community>"): Creator Hub > the game > Publish
  Settings > ownership transfer. Ids, saves and the URL stay; the game goes private and its servers close during the
  move; a request lasts 7 days, and a moved game cannot move again for 30. Models loaded with `InsertService` at run
  time must be uploaded again as the community ("User is not authorized to access Asset"), and animations and sounds
  need grants ([03](03-uploads-open-cloud.md), section 6). Check every pass and product after the move, and test on a
  private server before releasing it.
- **The join reward** ([09](09-monetization.md)): `IsInGroupAsync` keeps its first answer for the whole visit, so
  the server asks `GetGroupsAsync` fresh when it is claimed. Roblox's join box first (`GroupService:PromptJoinAsync`),
  a toast if they still aren't in, a card when paid. A "like the game" step in the same window reads as a reward for
  likes: keep it apart.

**A picture into a roblox.com form.** The browser pane has no file chooser, and the site refuses files fetched from
the Mac. Upload the picture through Open Cloud as a Decal no wider than 1024 px (cut a wider one into halves or
quarters); on the page, fetch `assetdelivery.roblox.com/v2/assetId/<decal>`, which names the image, then the image;
join the pieces on a canvas; set the form's file input through a `DataTransfer` and fire `change`. It shows a
placeholder until Roblox's moderators pass it.

**Roblox Events** (Creator Hub > the experience > Events): a 16:9 picture, a name and a subtitle of 25 characters
each, a description of up to 1,000, a start and an end (an end is required); Private is the draft. A public event's
times cannot be changed, so check the browser pane's time zone before typing one. The update is live by the start.
In the game, Unbox An Animal opens Roblox's own RSVP window (`PromptRsvpToEventAsync`) once per event per save, from
150 s after joining at a quiet moment, tutorial done, only while the event is public and not begun; the owner sets the
next event from the admin panel through one DataStore record.

**Discord, if the user wants one** (Unbox An Animal's, with no bots): Community mode and text only (no voice, so
AutoMod reads everything); verification High and rules screening before anyone talks; members post no links, files or
`@everyone`; forums for suggestions and bug reports with a required tag. Six AutoMod rules alert a staff channel:
flagged words; spam; mention spam (over 5, a 10-minute timeout); links and scam phrases ("free robux"); personal
questions and details ("how old are you", "what school", phone numbers); bad words in names. The owner's role is not
Administrator, and two-factor login is required for moderator actions once the owner has it. Discord is for 13 and
over; Roblox shows its link only to the players it allows.

**Updates.** After a funnel read, write an update plan: each choice the user makes numbered, with your pick, approved
before building; an outside reviewer's notes taken item by item into a fix table; then build in phases, each tested
and saved, not published (Unbox An Animal). Codes work once per player, in any letter case, and a wrong one gets a
kind answer.

## References

- [05](05-saves-remotes-security.md): fake receipts, the stand-in store, forged requests.
- [02](02-studio-and-sync.md): the Studio MCP, the lock, syncing by checksum.
- [09](09-monetization.md): the product list and the user's yes. [13](13-store-art.md): thumbnails and icon.
- [21](21-working-rules.md): what always waits for the user.
- Effects, animation and effect sounds have their own checks: [the VFX, SFX and animation
  skill](../../vfx-sfx-animation/SKILL.md).

## Before calling it done

Every step:

- [ ] One playtest of the step's main feature, through the Studio MCP.
- [ ] The console read: nothing of ours.
- [ ] A picture at 844 × 390 and one at 1920 × 1080 of anything new on screen, looked at, not just taken.
- [ ] Lint clean, `gen_config.py --check` up to date, `ALL TARGETS OK`, the scripts matched in Studio by checksum.
- [ ] Every test switch gone from Workspace, every custom device removed, then the place saved (a new version
      number seen).
- [ ] `PROGRESS.md` says what was tested, what was not, and where the pictures are.

Before a publish:

- [ ] The last pass done: five sizes, the tutorial, frame time with Studio in front, the console through a full loop.
- [ ] The reviewer audit run and its real findings fixed and shown.
- [ ] The release checklist gone through with the user; products and badges only after their yes.
- [ ] The user said yes to this publish, in chat.

## Mistakes that already happened

| What happened | The fix |
|---|---|
| `save_place` answered "NotNeeded" and nothing was saved | Look for the new version number after every save |
| A switched-off ScreenGui kept a stale size, and the bug showed only on a real phone (an earlier game of the same kit) | Never fade a window with a CanvasGroup; picture windows at the five sizes |
| Screenshots missed the purchase box and BillboardGuis, and landed late | Read those by their properties; wait 2 s before a picture |
| `execute_luau` read a module and got its own fresh copy | Read attributes and interface text, or use the QA bridges |
| Test clicks by instance path landed on the wrong button under the phone emulator (Roll Up Animals, step 23b) | Check the hit with the game's own hit test, or press through the server's door |
| Custom devices left behind showed up in later sessions | Remove every device made, before stopping the play |
| A playtest frame rate was judged with Studio behind other windows | Judge frame time only with Studio in front |
| The last-pass audit (Roll Up Animals, step 20) found: early events queued on remotes that only go to screens; analytics state kept after a player left; a save on leaving that said "saved" when it was not; a load over a save still locked elsewhere; a double pass grant; a reward's grant not saved before its show; dev commands that wipe saves working live; a failed badge lookup retried without a growing wait | Each fixed and shown in a playtest ([05](05-saves-remotes-security.md)) |
| A "1 IN 1" under every common reveal read as broken to the main session's check | Show the odds only when N is 2 or more ([06](06-economy-and-numbers.md)) |
| Fight for Animals' dev command that ends a fight wrote a hit of its own first, and hid for a day that a boss beaten in one blow gave no egg | Try every reward once through the real path (a real hit, a real press, a real stop and Play for a leave); a shortcut proves only the steps after it |
| A two-player test started fights with nobody in them (Fight for Animals) | Studio's test players have negative UserIds: no code treats only ids above 0 as real players |
| A two-player test launched on top of one still closing gave a server that never opened the place | Wait until all three processes are gone before launching again; stop one with `kill`, never `kill -9` |
| Fight for Animals' place had 133 saved versions and none published ("Your game has not been published"): the MCP's `save_place` never publishes | Publish separately, from Studio's File > Publish, on the user's yes; write the live version in `PROGRESS.md` |
