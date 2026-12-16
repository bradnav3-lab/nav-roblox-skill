# 05. Saves, remotes and security

How a player's save is kept safe and how the server stays in charge: the `Data` module (session lock, autosave,
the save on leaving, `Data.update` as the only writer), what happens when a save will not load, schema versions,
the one request door with its typed fields, rate limits and bounds, what the server decides, Robux purchases granted
only in `ProcessReceipt`, and how to test all of it in Studio, which cannot reach the DataStore by default. Read it
before writing any system that changes a save, takes a request from a screen or sells something. The code is in the
starter: `starter/src/server/Game/Systems/Data.luau`, `Actions.luau` and `Robux.luau`; annotated excerpts are in
`../references/code/`.

## Rules (always)

**The save**

1. **One module, `Data`, owns every save.** Nothing else calls `DataStoreService`.
2. **`Data.update(player, fn)` is the only way to change a save.** `fn` edits the save in place; `Data.update` marks
   it to be written, pushes the player's view to their screen and fires `Data.changed`. Check and change inside the
   same `fn`: two fast requests can never both pass a check made outside it.
3. **A session lock.** The entry is `{ data, lock = { job, sid, t } }`. A server takes the lock at load and refreshes
   it at every autosave. A lock held by another server and younger than `LOCK_SECONDS` (1,800) is never written
   over. The save on leaving lets the lock go, so the next server loads at once.
4. **An autosave every minute** (`AUTOSAVE = 60`), and a save at once (`Data.saveNow`) after anything the player
   would hate to lose: a purchase, a big roll, before a reveal is shown.
5. **The save on leaving is tried 4 times** (`RELEASE_TRIES`), with a growing wait; the save on shutdown
   (`BindToClose`) waits up to 25 seconds of Roblox's 30. An autosave tries once: the next one is its second try.
6. **A live server that cannot load a save kicks the player** ("Your save could not load right now. Please rejoin
   in a moment.") after 6 tries (`LOAD_TRIES`). It never starts them on an empty save: the next autosave would write
   the empty save over their real one.
7. **The save key is worked out once, at load, and kept in the session.** Every write goes back to that key. Never
   work it out again at save time.
8. **Every save has a schema version** (`v`, `Data.VERSION`). An older save is brought up to date at load, one step
   at a time (`MIGRATIONS`), then mended from a fresh save (`mend()`: every field present, of its type, inside its
   bounds). A save from a newer version is never written by an older server: the lock is let go and the player is
   asked to rejoin.
9. **The DataStore's name is the game's own** (`STORE_NAME = "<Project>_Save_1"`) and never changes once the game
   is live: a new name is an empty store, and every player starts again. A store belongs to one experience: if
   anything should ever carry into a later game, both must be places of the same experience, decided before launch.
   A save holds no names and no chat. When Roblox passes on a player's request to be forgotten, deleting their data
   is the game's job: register the key templates (`p_{UserId}`, and the test profiles' `prof_{UserId}`) under the
   game's Right to Erasure settings in Creator Hub so Roblox does it (the island horror game's way).

**Requests (remotes)**

10. **Three remotes, one door.** `State` and `GameEvent` go to screens only (each has an empty server listener, so a
    stray request is dropped instead of queued); `Action` is the only way in. Every request is `{ kind = "...", ...
    }` and is registered with `Actions.on(kind, fn, rate, burst)`.
11. **Every request is rate-limited twice:** its kind's own bucket (default 4 a second, burst 8) and the player's
    bucket for everything (30 a second, burst 60). A request over either is dropped before any system sees it.
12. **Every field is checked:** its type, that a number is whole and not NaN or infinite, its range, a string's
    length, that a string is whole UTF-8 (`utf8.len` is not nil), and that it is one of a known set. A malformed
    request is dropped without an answer. One value the DataStore refuses makes every later save of that player
    fail, so a player who could plant one could undo their losses (Unbox An Animal): `mend()` also scrubs the whole
    save before each write.
13. **The client never sends an amount.** It sends what the player chose (which item, which slot, which animal), and
    the server works out the price, the pay and the result from the config and the save. A field called `amount`,
    `price`, `worth` or `cash` from a screen is ignored.
14. **The server decides money, rolls, rewards, what touches what and who owns what.** The screen asks and then draws
    what the server says.
15. **The server reads the world itself.** "Is the player at the shop?" is answered from the character's position on
    the server, never from a flag the screen sends.

**Robux**

16. **A purchase is granted only in `ProcessReceipt`**, inside one `Data.update` that also records the receipt's
    `PurchaseId` in `save.receipts`. A receipt seen again grants nothing.
17. **`PurchaseGranted` is returned only after `Data.saveNow` succeeds.** If the save cannot be written, answer
    `NotProcessedYet`; Roblox sends the receipt again later, and the recorded `PurchaseId` stops a second grant.
18. **No purchase window opens for an id of 0**, for something the player already owns, or where `PolicyService`
    forbids it (paid random items, trading). The check runs before the window, on the server.
19. **Never test with a real purchase window.** Use the fake receipt (below).

**Studio**

20. **Studio cannot reach the DataStore by default** ("Studio access to APIs is not allowed"). `Data` then keeps the
    save in memory and says so in one line. Every playtest starts fresh. Test saves with the stand-in store, or after
    the user turns on Game Settings > Security > "Enable Studio Access to API Services".
21. **Test switches go on Workspace during play only**, and every one is read only when `RunService:IsStudio()`.
    None is ever in the saved place. Dev commands that wipe or swap a save answer "studio only" on a live server.
22. **Analytics: Studio and the owner's accounts send nothing**, and an event's fields are plain words: no commas,
    slashes, numbers or rarities in a name.

## The look (default, a reference overrides it)

What the player sees of this chapter is a few words. The defaults:

| Moment | Words (from the code) |
|---|---|
| a save will not load | kicked: "Your save could not load right now. Please rejoin in a moment." |
| the save is still open on another server | kicked: "your save is still open on another server: rejoin in a minute" |
| the game was updated under them | kicked: "This game has been updated. Please rejoin to play the new version." |
| a request refused for cash | toast "NOT ENOUGH CASH" in red (`FF5C7A`) |
| a product whose id is 0 | the price pill says "SOON" and nothing opens |

And the numbers (`Data.luau`, top):

| Constant | Value | Why |
|---|---|---|
| `LOCK_SECONDS` | 1800 | a lock not refreshed for 30 minutes belongs to a server that died |
| `AUTOSAVE` | 60 | a crash loses at most a minute |
| `PUSH` | 0.2 | the screen's copy of the save is sent at most 5 times a second |
| `LOAD_TRIES` | 6 | about 16 to 20 seconds of waiting before a kick (3 s apart while locked, 1.5 × try after an error) |
| `RELEASE_TRIES` | 4 | about 9 seconds of tries on leaving, shorter than a load's wait, so a quick rejoin finds the lock gone |
| `RECEIPTS_KEPT` | 200 | Roblox stops resending a receipt long before 200 newer ones |
| stale-lock take | only on the last load try, and only a lock not written for 2 × `AUTOSAVE` | a fresher lock may be a slow leaving save still trying |

## How to make it

### 1. A save's life

| When | What `Data` does |
|---|---|
| join | works out the key once (`p_<userId>`, or a Studio test profile's key); waits up to 30 s if this player's own leaving save is still being written on this server; takes the lock with `UpdateAsync` (returns nil, writing nothing, if another server holds it); migrates and mends; pushes the view; fires `Data.loaded` |
| play | `Data.update` changes it; the view is pushed at most every 0.2 s; an autosave every 60 s writes it and refreshes the lock |
| a big moment | `Data.saveNow(player)` writes at once and returns whether it did |
| leave | fires `Data.leaving` (systems put their last numbers in); writes with up to 4 tries and lets the lock go |
| shutdown | `BindToClose` writes every session at once, waiting up to 25 s |

A write is refused (and counts as not saved) when the lock has another session's `sid`: the player joined another
server, whose copy is newer.

### 2. Adding a save field

1. Add it to `Save` in `src/shared/SaveTypes.luau`.
2. Give it a default in `Data.fresh()`.
3. Bound it in `mend()` (a number clamped, a list trimmed, a string's length capped). `mend` already fills any field
   that is missing or of the wrong type from `fresh()`.
4. Only if an old field **changes meaning** (a rename, a new unit): add a step to `MIGRATIONS` and bump
   `Data.VERSION`. Never edit a step that has shipped; add the next one. Never change what a saved id means once
   the game is live (an animal, an item, a rarity): add a new id instead.

```lua
-- version 2 renames "gold" to "cash":
local MIGRATIONS: { [number]: (any) -> () } = {
	[1] = function(d: any)
		d.cash = tonumber(d.gold) or 0
		d.gold = nil
	end,
}
Data.VERSION = 2
```

**A timer is a timestamp.** Save when a thing is done (`doneAt = os.time() + seconds`), and for income the time it
was last collected and its rate; work out what is owed when someone asks. Nothing ticks on the server for each
object, and offline time comes out right by itself (BreedASlime).

**Test the biggest save a player can reach.** Build it in a test (every item, every index page, the longest lists)
and fail it far below Roblox's 4 MB for one entry: BreedASlime's measured about 176 KB, and its test fails above
410 KB. A world players can edit outgrows one entry: compress it and split it across keys, planned before the
first save (Rox World).

### 3. A request, checked

The door (`Actions`) checks the shape (a table with a string `kind`), that the player is still in the game, that the
kind is registered, and both buckets. The handler checks the rest:

```lua
-- a whole number in [lo, hi], or nil (NaN, infinities, fractions, strings and tables all fail)
local function whole(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= math.floor(v) or v < lo or v > hi then
		return nil
	end
	return v
end

Actions.on("upgrade_buy", function(player, msg)
	local i = whole(msg.i, 2, #GameRules.UPGRADES)       -- the field
	if not i then return end
	local price = GameRules.upgrade(i).price             -- the server's price
	local bought = false
	Data.update(player, function(s)                      -- check and change together
		if s.upgrades + 1 == i and s.cash >= price then
			s.cash -= price
			s.upgrades = i
			bought = true
		end
	end)
	Actions.tell(player, if bought then "upgradeBought" else "shopNo", { i = i })
end, 2, 4)
```

For a string field, check it against a known set (`if not KINDS[msg.kind2] then return end`) and cap its length.
For a list, cap its count before looping over it. For a player named in a request (a gift, a trade), find them with
`Players:GetPlayerByUserId` and check they are on this server.

### 4. What the server decides

| Thing | How the server decides it |
|---|---|
| money | every price and pay from `EconomyConfig` through the rules module; every change inside `Data.update`; every change logged with its source (`Analytics.cash`) |
| rolls | `Random.new()` on the server, at the moment of the reward; saved (`Data.saveNow`) before the screen is told, so what is shown is what was given |
| "1 IN N" | from the config's derived table, never typed ([06](06-economy-and-numbers.md)) |
| touches | the server's own reading of positions and distances (`(a - b).Magnitude <= reach`), never a "I touched it" from a screen |
| ownership | who holds an item is a field the server sets; a request to use, sell or place it names its id, and the server checks it is theirs |
| a reveal | the result never reaches a screen before its show: the screen's copy of the save shows an unopened egg as a stub, with no animal, size or mutation in it (BreedASlime) |
| a show the prize waits for | when the server waits for the screen to say a show is over, it bounds that both ways: a "done" before the show's shortest length is not believed, and after the longest the server carries on alone (Fight for Animals: 6 s and 80 s) |
| "buy the next level" | the request carries `at`, the level the sign showed; the server refuses with `changed` when the next level is another, so a double tap or lag never buys two (Unbox An Animal) |
| a once-only claim | a daily gift or an event present writes its claim mark before the grant, and takes it off if the grant throws: never given twice, never lost (Unbox An Animal) |
| a numbered tag ("first 500") | one `UpdateAsync` ledger hands out the numbers and keeps each player's own, so a crash or a wiped save gets the same number back; bump its key before launch so testing used none (Unbox An Animal's OG tag) |
| trading, if the game has it | items only, never cash; any change takes both players' "ready" off, then a 5 s locked countdown shows the whole offer; the server checks both still own everything at the swap and saves both before telling them; a hold before an item can be traded again, a daily cap, and a warning when one side is worth under a tenth of the other (BreedASlime's plan) |
| movement | Roll Up Animals read every rider's position on the server each frame and flagged a speed or height no honest player can reach; a flagged player could not catch, hold or be paid for that second. A 194-stud teleport was flagged and caught nothing; a lag spike raises the same flag, so a flag costs a second, never a run. The game's own teleports reset the check, or the player is pulled back (Mine A Diamond) |

### 5. Robux purchases

The flow in `Robux.luau`:

1. A priced button sends `robux_buy { key }`. The server's `refuse()` checks the id (0 means "soon"), whether it is
   already owned (a pass, or a "once" product), and `Policy` (paid random items, trading). Only then does it call
   `PromptProductPurchase` or `PromptGamePassPurchase`.
2. Roblox calls `ProcessReceipt`. `receipt(info)` finds the player and the product by id; if either is missing it
   answers `NotProcessedYet`.
3. `Robux.handle` looks for `save.receipts[purchaseId]`. If it is there, the grant already happened: it answers
   `PurchaseGranted` only once a save succeeds.
4. Otherwise one `Data.update` grants the product **and** records the `PurchaseId`.
5. `Data.saveNow(player)`: `PurchaseGranted` if it wrote, `NotProcessedYet` if not.

Passes are Roblox's word: `UserOwnsGamePassAsync` at every join (cached), and again when a purchase window reports a
pass bought (that report comes from the buyer's own screen, so it only starts the asking). A check already running
for a player and pass is not started twice. A pass owned is written into `save.passes`, which every system reads.

A choice made before a purchase (which animal of three, which friend for a gift) is written into the save before
the window opens: the receipt may only come next visit. A pass bought from the game's page during a visit sends the
game no event, so a game asks again every few minutes as well (BreedASlime).

A "once" product the player already has when its receipt arrives (two bought in a race) is paid back in cash. A pass
given as a gift goes to the friend if they are on this server and do not own it; otherwise the buyer is paid back.

### 6. Testing saves in Studio

| Way | How | Tests |
|---|---|---|
| memory (default) | nothing: Studio without API access keeps the save in memory | everything but the store |
| the real store | the user turns on "Enable Studio Access to API Services" | real loads and saves (your own account's save: careful) |
| the stand-in store | start the play with test arguments `{ standIn = { store = { [key] = entry }, failLoad = true } }` through `StudioTestService` | the live rules: lock, retries, kicks, a seeded store |
| fail switches | Workspace `GAME_FailLoad = true` / `GAME_FailSave = true` during a stand-in play | a load that kicks after 6 tries; a save that fails 4 times and keeps the old entry |
| the QA bridge | `ServerStorage.GAME_DataQA:Invoke(cmd, name, ...)`: `"save"`, `"set"`, `"key"`, `"lock"`, `"close"`, `"migrate"`, `"store"`, `"played"` | read or set a save, plant another server's lock, run a close, run a migration |
| test profiles | the dev command `profile <name>` (Studio only) | a fresh player (the tutorial) without touching your real save; `profile main` goes back |

Roll Up Animals' save test, worth repeating for any new game on the stand-in store:

- **A, empty store:** load new, play, buy something, leave. The stored entry equals the session's save and the lock
  is gone.
- **B, seeded with A's entry:** every field comes back.
- **Failed save:** 4 tries in about 9 s, then "save failed", and the store keeps the old entry.
- **C, a held lock:** another server's lock makes the load wait, then kick ("still open on another server").
- **D, closing:** Stop writes every save and lets every lock go.
- **Failed load:** 6 tries, the kick message, and "0 saves to write" at close.

### 7. Testing purchases

Never press a real priced button in a test. While the ids are 0 no window can open anyway.

- **A fake receipt:** Workspace `GAME_TestReceipt = "<key> <purchaseId>"` (for example `"CashPack1 test-1"`). The
  first player gets it through `Robux.handle`, exactly as a real receipt; the answer is written to
  `GAME_TestReceiptResult`. Send the same `purchaseId` twice: the second must answer `PurchaseGranted` and grant
  nothing.
- **A pass:** Workspace `GAME_TestPass = "VIP"`, as if Roblox said the first player owns it.
- **The QA bridge:** `ServerStorage.GAME_RobuxQA:Invoke(cmd, userId, key?, purchaseId?)` with `"receipt"`, `"pass"`,
  `"state"`, `"prompts"` (windows opened by this server: 0 while every id is 0) and `"buy"` (a priced press through
  the same checks).
- **A failed save during a grant:** with `GAME_FailSave = true` on the stand-in, a receipt must answer
  `NotProcessedYet`.

The creator owns every pass, so the owner's own save never looks like a new player's: test passes with
`GAME_TestPass` on a test profile.

### 8. Forged requests

Before calling a system done, drive it from the server with bad requests, through the same door:
`ServerStorage.GAME_ActionAs:Fire(player, { kind = ..., ... })` (Studio only). Roll Up Animals sent wrong types, a
stale or wrong `at`, `0.5`, `NaN` and `"1"` for a whole number, out-of-order and out-of-range indexes, purchases
without the cash, requests from the wrong place, unknown kinds and messages carrying `worth` and `cash` fields. Each
must change nothing.

## References

- `starter/src/server/Game/Systems/Data.luau`, `DataStandIn.luau`, `Actions.luau`, `Robux.luau`, `Policy.luau`,
  `Analytics.luau`, `Dev.luau`.
- `../references/code/data-lock.luau` (the lock, annotated), `../references/code/server-system-remote.luau` (the door
  and a handler, annotated).
- Products, prices and the user's yes: [09](09-monetization.md). The release questions about purchases:
  [20](20-testing-and-release.md).

## Before calling it done

- [ ] Every change to a save goes through `Data.update`; the check and the change are in the same `fn`.
- [ ] New save fields are in `SaveTypes`, `fresh()` and `mend()`, with a migration step and a version bump only if an
      old field changed meaning.
- [ ] Every new request has `Actions.on` with a rate, checks every field's type and range, and takes no amount.
- [ ] Every position or distance the system trusts is read on the server.
- [ ] A reward is rolled and saved before it is shown.
- [ ] A fake receipt sent twice grants once; a failed save answers `NotProcessedYet`.
- [ ] With the stand-in store: a failed load kicks and writes nothing.
- [ ] Forged requests through `GAME_ActionAs` change nothing.
- [ ] No test switch, test profile or stand-in left in the saved place.

## Mistakes that already happened

| What happened | The fix |
|---|---|
| A Studio test save was written over a real one: the closing save waited for the leaving save, which forgot which test save the player was on, and worked the key out again as the real one (Fight for Animals, 2026-12-05) | The key is worked out once, at load, kept in the session (`s.key`), and every write uses it |
| A player back on the same server could load the older copy while their leaving save was still being written, then write it over the newer one (Roll Up Animals, step 4 review) | Each session has its own `sid` in the lock, and a load waits up to 30 s for that player's own leaving save on this server |
| A save on leaving answered "saved" when it had not been (step 20 review) | It reports the truth; a receipt granted while the player left is saved again |
| A save still locked on another server was loaded over (step 20 review) | The last load try takes a stale lock only if it is older than 2 autosaves; otherwise the player is kicked with "rejoin in a minute" |
| A change made while a save was on its way could be marked clean and lost (step 4 review) | The save is marked clean when the snapshot is taken, and marked dirty again if the write fails or is blocked |
| A newer version's save was changed and written back by an old server (step 4 review) | It is never written; the player is asked to rejoin |
| The pass check could run twice at once for the same player and pass, a double grant (step 20 review) | A `confirming` guard per player and pass |
| Remotes that only go to screens queued requests fired at them (step 20 review) | An empty `OnServerEvent` on each, so they are dropped |
| Analytics kept a state for a player who had already left, a small leak (step 20 review) | States are cleared on leaving and never made for a player who is gone |
| `wipe`, `og` and `profile` dev commands worked on a live server (step 20 review) | `STUDIO_ONLY` commands answer "studio only" outside Studio |
| A ball's pop could be shown before its save was written (step 4 review) | Three save tries in the pipe; the pop waits for one to succeed |
| An analytics field with a comma and a slash in it arrived blank | Plain words only in event fields |
| Event names carrying a rarity (one name per rarity) ran Unbox An Animal past Roblox's limit of 100 event names | Fixed names; a number is spelled as a word ("Pressed One") and a rarity is never part of a name |
| A window the screen said closed "not bought" had been bought. Its late receipt was taken for the next window of that product, opened a second later on another crate, so the player got that crate's look (Unbox An Animal, found by the storm test) | What the screen says about a window is never proof. For 5 s after such a close, and 60 s after a window nothing was said of, or until its receipt comes, no window of that product opens on an item that looks different |
| A Studio test load with saving off wrote the migrated save back to the test profile (Unbox An Animal) | A test load migrates a copy and leaves the stored save as it was |
| A comment line inside a `Products.luau` entry broke the product tool, which reads the file line by line | No comments inside an entry |
