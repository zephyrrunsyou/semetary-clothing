# semetary.

A Roblox homestore for the [semetary.](https://www.roblox.com/communities/612199852/semetary) community: walk the street, try on outfits, buy the pieces you like.

![semetary.](page/thumbnails/1-semetary.png)

- **Mannequins** line a graveyard street, white fits on the left and black ones on the right. Hold E next to one (or its prompt on a phone) to see every piece, try it all on, or buy it in one prompt. Pieces you already own aren't charged again.
- **All Fits** shows every outfit in one window, ten to a page (four on a phone), with the fit of the day first. **Random Fit** picks one for you.
- **Outfit codes** take you straight to a mannequin. Its code is on the prompt.
- **Other players' fits** can be tried on and bought too. Hold F next to someone (or their prompt on a phone).
- **Currently Wearing** lists what you have on, with prices, and takes pieces off. **Save To Roblox** keeps the look as an outfit or as your avatar, once you own the pieces.
- **Boards** behind the spawn show who spent the most and what people are buying right now, on every server.
- **Posters** advertise the community's tees and invite players to join it.
- The **Actions** menu also has sprint, freeze pose, photo mode, hiding other players, avatar reset, invites and the next song.
- **Members** of the community have its name in front of theirs in the chat. Roblox ends such tags in [May 2027](https://create.roblox.com/docs/chat/platform-integrated-chat).

## Open it

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder.
2. Build the place and open it in Roblox Studio:

   ```
   rojo build -o semetary.rbxl
   ```

3. To see code changes live, run `rojo serve` and connect with the [Rojo plugin](https://rojo.space/docs/v7/getting-started/installation/).

The files are the source of truth. Changes made in Studio are lost with the next build.

## Publish it

1. In Studio, choose **File > Publish As** and pick **semetary.** as the creator, not your own account. Roblox pays the owner of the game 40% of every item sold in it (10% of a Limited that a player resells), and the creator of the item 30%. With the community as the owner, it earns 70% on its own tees and 40% on everything else in an outfit.
2. Still in Studio, turn on **Allow Third Party Sales** under **File > Experience Settings > Security**. Without it only the community's own tees can be sold. Check in the **Avatar Settings** window that avatars are **R6 Only**.
3. Fill in the page with [page/listing.md](page/listing.md). It has the name, the description, the images and the settings.
4. Release it with **File > Publish > Continue**: until then only the community's developers can join. The community owner must have passed Roblox's age check. [Who can play](page/listing.md#who-can-play) explains how to open the game to everyone.

The spending board keeps its numbers in the ordered data store `RobuxSpent`, which you can also register as a [Roblox leaderboard](https://create.roblox.com/docs/players/leaderboards). It counts the full price of pieces from the street, so buyers with a Roblox Plus discount or a [regional price](https://create.roblox.com/docs/production/monetization/regional-pricing) paid less than it says. Pieces bought from other players' fits don't count, because anyone can wear an item of their own and put any price on it. Studio uses a store of its own, `RobuxSpentStudio`, because nothing bought there is paid for.

## See what sells

Once the game is released, **Analytics > Explore** in the Creator Dashboard has three events of its own, up to a day behind:

| Event | Counts | Broken down by |
|---|---|---|
| `OutfitTried` | outfits tried on | outfit code |
| `OutfitVisited` | trips to a mannequin by outfit code or Random Fit | outfit code |
| `ItemSold` | pieces from the street that were sold; the sum is their full price in Robux | item name |

## Add an outfit

1. Give each new item a name in [Items.luau](src/shared/Catalog/Items.luau). The id is the number in the item's Marketplace link.
2. Add the outfit to `Light` or `Dark` in [Outfits.luau](src/shared/Catalog/Outfits.luau):

   ```lua
   {
   	code = "FIHBOWL1",
   	skin = "Black",
   	Shirt = Items.Tees.fih,
   	Pants = Items.Pants.blackChainPantsWhiteSneakers,
   	Hat = { Items.Hat.fishBowlHead },
   },
   ```

   The order in the list is the order on the street, starting at the gate. There is room for 44 outfits per side; pedestals without one don't appear in the game.
3. Check that everything can be bought, then that nothing else broke:

   ```
   lune run scripts/check-catalog
   lune run scripts/check
   ```

4. Build the place again, open it and choose **File > Publish As**. Pick the existing game and its start place, not a new one. Then restart the old servers in the Creator Dashboard.

Creators take items off sale without warning, so run `check-catalog` every now and then. In the game such an item reads "Off-Sale" and is left out of **Buy All**.

## Change something else

| What | Where |
|---|---|
| Community, speeds, board sizes | [Config.luau](src/shared/Config.luau) |
| Poster headlines | [AdvertCopy.luau](src/client/AdvertCopy.luau) |
| Playlist | [Songs.luau](src/client/Songs.luau) |
| Colours and fonts | [Theme.luau](src/client/Ui/Theme.luau) |
| Street, gate, chapel, graves | [scripts/map](scripts/map), then `lune run scripts/build-map` |
| Lighting and game settings | [default.project.json](default.project.json) |

Server code is in [src/server](src/server), client code in [src/client](src/client), and what both use in [src/shared](src/shared).
