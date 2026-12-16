# 9. Monetization: passes, products and the shop

What a game like this sells for Robux, at what price, where the offer sits, and the rules that keep it fair to kids
and inside Roblox's rules. Read this when you write the bible's money section (section 11), when you build the shop
or any priced button, and before anything is created on Roblox. Nothing in this chapter is ever created without the
user's yes: the session writes a proposal, the user reads every product and price, and only then does a tool create
them. The shop window itself is built from the kit ([10](10-gui-and-hud.md)); receipts and the server side are in
[05](05-saves-remotes-security.md); effect numbers live in the economy config ([06](06-economy-and-numbers.md)).

## Rules (always)

1. **Every product and price is shown to the user before any is created.** Until their yes, every id is 0, the shop
   says SOON on each price, and no purchase window can open. Products are created only by the tool, which refuses any
   other universe. If the user says "make what the research supports and tell me after", take it with a ceiling
   (about 15 items, inside the prices already used), then list every item and price (Fight for Animals).
2. **No Robux window opens unless the player pressed a button with a price on it.** Never on a wall, a heavy item, a
   loss, a timer or a join. (Unbox An Animal opened one when a crate was too heavy: 8,327 windows in 7 days for 18
   sales, and 745 visits ended on closing one.)
3. **Robux never buys a win over another player that cash cannot also buy.** Nothing for sale shields a prize or
   knocks one loose; a Size-Up Ball gives no edge over players; anything bought that is an event is for everybody in
   the server, the buyer named.
4. **Never for sale:** the stat itself (Roll Power), the training machine (the wheel), an animal, a prize, a like.
   Sell speed-ups, luck, slots, time and looks.
5. **Odds are shown beside the price** of anything that changes a roll (one press away, an ODDS window), as
   percentages, before the purchase. Where Roblox restricts paid random items for the player
   (`PolicyService:GetPolicyInfoForPlayerAsync(...).ArePaidRandomItemsRestricted`), those items are hidden; an answer
   that is missing or unknown counts as restricted (`~= false`). The fuller rule, from BreedASlime's research:
   - a roll bought with a currency that Robux can buy counts as paid too;
   - the odds sit behind a button that says ODDS (an (i) alone is not enough), add up to exactly 100%, and every
     outcome gives something;
   - a restricted player gets a plain, non-random way to the same value (pick 1 of 3 shown items is not random);
   - a game pass is also sold in the Store on the game's page, outside the game, where the game cannot hide it: an
     item that changes a roll is a developer product, or a pass the user marks Unlisted in the Creator Dashboard;
   - luck bought for the whole server reaches restricted players' rolls too: decide with the user whether it skips
     them.
6. **Granted only in `ProcessReceipt`,** through the save module's one way to change a save, with the receipt's
   purchase id recorded in the same change (a receipt seen twice grants once). The save is written before
   `PurchaseGranted` is returned; if it can't be, return `NotProcessedYet` and Roblox sends it again.
7. **Passes are Roblox's word.** Ask `UserOwnsGamePassAsync` at join (cached) and after a purchase window says one was
   bought (the screen's report only starts the asking). With free-trial passes, a permanent grant checks
   `GetPassOwnershipAsync(...).Owned`. A pass that needs another pass is checked only inside the game; one bought in
   the Store on the game's page skips the check, so owning it alone must still do something (BreedASlime).
8. **Prices are read at run time** (regional pricing is on). The number in the product list is only what a product is
   created with.
9. **Fair to kids:** no fake countdowns, no tricking a tap, no "last chance" that isn't. A real countdown (the Starter
   Pack's three days) is fine, and so is a sale ribbon ("20% OFF", the old price struck through) for 7 days after a
   real price cut. Never sell the last piece of a set (complete-the-set draws are against the law in Japan), and never
   charge to trade.
10. **Likes and favourites are never rewarded,** and nothing a player buys is announced to other servers.
11. **No gambling and no simulated gambling.** Nothing is bet; a dice roll is a show over the server's roll.
12. **Tested with a fake receipt, never a real prompt.** The creator owns every pass, so the owner's own save never
    looks like a new buyer's.
13. **Analytics names the funnel steps, never the price or the item** in an event name: the Shop funnel is Window
    Opened, Prompt Shown, Bought.

## The look (default, a reference overrides it)

The money design Roll Up Animals proposed (a proposal only: the reference game's designer has not yet said yes, so
nothing exists on Roblox). Prices are in Robux.

**Passes** (bought once, kept for ever; each also sold as a gift for another player in the server, as a second
product at the same price):

| Pass | Price | What it gives | Why this price |
|---|---|---|---|
| 2x Cash | 299 | all cash doubled | Unbox sells it at 399, the genre goes as low as 99; a new game sits between |
| Lucky Dice | 249 | a golden extra die on every pop (a luck item: hidden where restricted) | Unbox's Lucky is 349 |
| VIP | 399 | +20% cash, VIP before the name over the head and in chat, and a third perk the designer has yet to pick | the top pass, stacks with 2x Cash |
| Pen +4 | 249 | four pen slots past the 16 cash buys | same as Unbox's |
| Away Pass | 149 | full income for 24 hours away (free: half for 8), night balls in half the time | same as Unbox's 24h Offline |

Roblox Premium members get +10% cash, free.

**Products** (more than once, unless "once"):

| Product | Price | What it gives |
|---|---|---|
| FAST LAPS x2, x4, x8 | 14, 29, 79 | laps count 2, 4, 8 times, for ever, through every rebirth; in order, once each. **The lead offer:** Unbox's cheapest training step at 14 was 93 of its first 168 sales |
| Starter Pack | 99 | an hour of the player's own cash, 30 minutes of 2x Luck and a Beach Ball; once, only in the first 3 days, a real countdown |
| 2x Luck / 2x Cash / 2x Laps, 30 minutes | 49 / 39 / 39 | impulse buys, sold beside where they matter |
| Server Luck x2 (15 min) / x4 (30 min) | 249 / 999 | for everybody in the server, the buyer named in that server |
| Call a Stampede | 149 | a stampede now, for everybody here |
| Weather in a Bottle (6 kinds) | 99 each | the chosen weather now, for everybody: its mutation 8 times likelier for 3 minutes |
| Size-Up Ball | 39 | the next run may grow one size past the limit; no edge over players |
| Cash packs | 29, 79, 199, 499, 999 | 10 min, 30 min, 2 h, 6 h, 12 h of the player's own income (so they never break the economy) |
| Sixth Hamster | 199 | one more hamster and one more night ball (once) |
| Looks-only trails and pop effects | 49 to 149 | in the list but hidden until their effects are built |

**The shop's order** (an outside reviewer's, for Unbox An Animal): the cheap strong offer first, with the starter
pack; then passes (owned ones at the end, still giftable); random crates; server luck; cash; boosts; a FREE "join the
community" card last. A card for random items shows each prize's picture with its chance under it and an ODDS
button, and sells x1, x3 (save 10%) and x10 (save 20%, BEST VALUE); what was bought opens on screen at once, rarest
last, TAP TO SKIP, each rolled and saved in the receipt first. A mixed crate never makes the top rarity cheaper than
its own crate. A bundle of passes is offered only to a player who owns none of them (Fight for Animals' MEGA PACK).
A priced button needs no "are you sure": Roblox's purchase box already asks.

**One offer at a time, in one place** (Unbox An Animal's plan, with BreedASlime's limits). One slot in a fixed HUD
place shows an offer picked by what the player just did, for 25 to 60 s with a shrinking ring: NOT ENOUGH CASH shows
the smallest cash pack that covers the gap; a full pen, a slot; right after a rebirth, 2x Cash; back after 30 minutes
or more, the away pass. At most one new offer every 3 minutes, except one answering a press; never in the tutorial,
an opening, a reveal or an open window; never a pass already owned. Offers follow progress, never what a player
spent. Count `OfferShown` and `OfferBought` with the offer as a field, and drop the ones that don't earn.

**Where offers sit:** where the feeling is. FAST LAPS at the wheel, luck beside the POP pad, Pen +4 on the BIGGER PEN
sign, everything in one SHOP window (a HUD button). A boost running shows its minutes left over the cash counter.

**Not in the first version:** a second currency, trading, a subscription, rewarded video ads. Each is a later
decision with the user.

Pictures: `../references/design/shop-starter-pack-desktop.jpg`, `../references/design/shop-boosts-phone.jpg`.

## How to make it

### 1. Why players pay in this genre

From Unbox An Animal's real numbers: 180 of 11,335 players who saw a purchase window bought (1.6%); 93 of 168 product
sales were the cheapest training step at 14 Robux. So:

- **The cheapest training step is the best seller.** Make it small, early and permanent, and put it at the machine.
- **Luck sells, and luck for the whole server sells best,** because the buyer is named and everybody benefits.
- **Passes are for the committed;** price them against the genre (2x Cash 99 to 399).
- **Windows nobody asked for lose players** (rule 2).

### 2. Write the list into the bible, then show the user

1. Write the bible's section 11: every pass and product with its price, what it gives, why that price (compared with
   the genre), and where its offer sits. Put each effect's numbers in `config/economy.json` (for example
   `robux_effects`), and run the simulator: a pass must not skip the game's walls.
2. Write the same list for the user in plain words, in a `docs/FOR_THE_USER.md` "What waits for your yes": passes,
   products, badges, and the other things only they decide (the public name, thumbnails, who can play, server size).
   End each with the exact words to say yes, and say they can change any price first.
3. Ask in chat. Wait for a clear yes. A yes to products is not a yes to badges or to publishing.

### 3. The one product list in code

The reference game keeps one list, `src/shared/Products.luau`, with one line per pass or product:

```lua
-- flags: random  changes a roll: hidden where paid random items are restricted, odds one press away
--        server  for everybody in this server, the buyer named
--        once    bought once only
--        hidden  not shown in the shop (a gift, or a look not built yet)
	pass("Cash2x", 299, "2x Cash", "All the cash you earn is doubled, forever."),
	product("FastLaps2", 14, "FAST LAPS x2", "Every lap on your wheel counts twice.", "prod_fast_laps_2", { once = true }),
```

- **Each entry stays on one line, with no comment inside it:** `tools/create_products.py` reads the list line by line
  (a pass is key, price, name, description; its icon is `pass_<key>`; a product adds its icon name and its flags).
  Each pass also gets a "(Gift)" product at the same price.
- `src/shared/ProductIds.luau` holds every id, all 0 until the tool writes it. It is generated, never edited by hand.
  A 0 shows SOON and can never be prompted.
- `src/shared/RobuxRules.luau` (the reference game's; the starter has none: write it when the first pass changes a number) turns a save's passes and boosts into multipliers (`cashMult`, luck tries, lap
  multiplier), reading every number from the config.
- `src/server/Game/Systems/Robux.luau` does the rest: the buy request from a priced button (`robux_buy { key }`, or
  `robux_gift { key, to }`), checked against the id, the order (FAST LAPS x4 needs x2), the Starter Pack's days, what
  the player owns, and the policy; then the window; then the receipt. A "once" product bought twice in a race is paid
  back as the biggest cash pack its price covers. An event for everybody happens once, in this server only.

### 4. Creating them, after the yes

```bash
python3 tools/create_products.py                     # lists what it would make, makes nothing
python3 tools/create_products.py --create            # creates what is missing (by name), on this game only
python3 tools/create_products.py --create --prices   # sets every price and description again from the list
python3 tools/create_products.py --create --off      # takes off sale what the list marks off
```

It reads `config/roblox.json` (refuses while an id is 0 or if it is another game's universe), uploads each icon,
creates each item at its listed price (never one twice), and writes `src/shared/ProductIds.luau` and
`config/products.json`. A 401 or 403 stops it and names the missing scope. Then sync the scripts into Studio,
check in a play that every SOON has become a price, and log the ids in `PROGRESS.md`. Never open a real purchase
window to test: use a fake receipt (below).
Uploads and keys: [03](03-uploads-open-cloud.md), [01](01-setup-and-keys.md).

### 5. Testing without buying

Test switches on Workspace during play, never saved:

- `GAME_TestReceipt = "<key> <purchaseId>"`: a fake receipt through the same handler as a real one, by the product's
  key (its id can be 0); the decision is written to `GAME_TestReceiptResult`. Send the same purchase id twice to prove
  it grants once.
- `GAME_TestPass = "<key>"`: as if Roblox said the player owns that pass.
- A QA bridge (`ServerStorage.GAME_RobuxQA`) answers the save's Robux side, the windows opened (0 while every id is 0)
  and a press of a priced button through the same checks as the screen's.

### 6. Badges

Badges are public, so none is created before the user's yes. Write the list (the reference game proposed 18: First
Pop, First Legendary, First Mythic, First Ancient, The Sunroller, Rebirth 1, 3, 6 and 12, OG, and one for each
zone's alpha) with how each is earned and its icon. A badge earned before it exists is recorded in the save and
given the first time the player plays after it does. Creating a badge may cost Robux after the free ones each day:
say the cost before any that isn't free.

### 7. Other ways games earn (later, each with the user)

| Way | Note |
|---|---|
| Subscription | one tier, at least 49 Robux a month; made by hand in the Creator Dashboard (Open Cloud can't). Only one: stacked memberships drew boycotts. Ask its status at join, when it changes, 2 s after its window closes and every 15 minutes |
| Rewarded video ads | need about 2,000 monthly visitors; a fixed reward, through `ProcessReceipt` on its own product that the game's shop refuses to sell; 3 a day; a player who leaves mid-ad gets it next visit; a day's ads give less than a day of the subscription |
| Creator Rewards | Roblox pays for being a spender's first game of the day, so a welcome back and a streak at join help |
| Private servers | for example 99 a month |
| Price optimization | Roblox's own tests, once there are about 60,000 transactions a month |
| Group join reward | allowed (never for a like or a favourite); the server checks membership when it is claimed, once per save |
| Codes | a box in Settings |
| Notifications | 13 and over, opt-in, one a day at most, never fake urgency |

### 8. The release lines that touch money

At release ([20](20-testing-and-release.md)), in the Creator Dashboard's Maturity and Compliance questions: yes to
**digital purchases**, and yes to **paid random items** if any product changes a roll (luck boosts, Server Luck,
Weather in a Bottle). The odds must be printed in the game before purchase. Paid random items alone raise the age
rating in some countries (Fight for Animals' preview: Brazil 18 with them, 14 without; Australia Mature): tell the
user when spins or luck for Robux are being decided.

## References

`../references/design/shop-starter-pack-desktop.jpg` (the SHOP window with the Starter Pack's real countdown, SOON
on every price while ids are 0, and ODDS beside a luck item), `../references/design/shop-boosts-phone.jpg` (the
boosts tab on a phone). The reference game's proposal is its `docs/FOR_THE_USER.md`; Unbox An Animal's numbers and
extras are its `docs/MONETIZATION.md`.

## Before calling it done

- [ ] The bible's section 11 lists every pass and product with its price, effect, reason and where its offer sits.
- [ ] The user has seen the whole list and said yes; until then every id is 0 and the shop says SOON.
- [ ] No window opens except from a button with a price; no product beats another player.
- [ ] Every luck item shows its odds and hides where paid random items are restricted.
- [ ] Grants happen only in `ProcessReceipt`, saved first, once per purchase id (proved with a fake receipt sent
      twice).
- [ ] Prices are read at run time; the list's price is only the creation price.
- [ ] The Shop funnel logs Window Opened, Prompt Shown, Bought; no event name carries a price or an item.
- [ ] Badges and products created only after their own yes; the ids written by the tool, never typed.
- [ ] The release questions say yes to digital purchases and to paid random items if any.

## Mistakes that already happened

| What went wrong | The fix |
|---|---|
| Unbox An Animal opened a Robux window when a crate was too heavy: 8,327 windows in 7 days, 18 sales, 745 visits ended on closing one | A window opens only from a button with a price on it |
| Paying for each attempt made Unbox feel bad (its designer: *"it kind of ruins the game having to pay for them"*) | A run is free for ever; Robux speeds up, never gates, the attempt |
| A comment inside a product entry broke the product tool, which reads the list line by line | One line per entry, no comment inside it |
| The owner's own save always looked like a buyer's, because the creator owns every pass | Test with a fake receipt and a test switch, or a second account |
| Moving a game to a community broke models uploaded by the owner's personal account | Upload as whoever owns the game from the start (`creator_group_id` in `config/roblox.json`) |
| Unbox An Animal's cash packs stayed flagged "random" after cash stopped buying rolls, so restricted players saw no packs and the cash "+" opened nothing | Check the flags whenever what a currency buys changes; a "+" falls back to the top of the shop |
| VIP's third perk was a die on the Daily Ball, and the Daily Ball was removed | When a feature goes, check every pass and product that touched it, and ask the user what replaces it |
