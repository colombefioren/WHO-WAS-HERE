# What detective and adventure games taught this chapter

Playtest feedback on the earlier build was blunt. The ward felt empty, the story only made sense in hindsight, and several puzzles read like riddles. Most of them were also just locked doors between rooms. Paloma carried nothing, and the hints were too vague to help.

Before the rewrite we read how well-loved detective and adventure games handle the same problems. This page records what we took from each, and where it shows up in The Listening Ward.

## Deduction comes from evidence the player can hold

- **Return of the Obra Dinn** (Lucas Pope). Every deduction rests on something you can see and check again: a face, a uniform, a voice. The game never asks you to guess what the designer meant. *Sources: Film Stories (filmstories.co.uk) and Game Developer (gamedeveloper.com) on the game's design.*
- **The Case of the Golden Idol** (Color Gray Games). Each scene gives you a finite set of words and clues, and you fill blanks with them. Wrong answers tell you how many are wrong, not which. *Sources: [Game Developer on the game's design](https://www.gamedeveloper.com/design/case-of-the-golden-idol) and Adventure Game Hotspot's review.*

**Used here.** Every answer in the chapter is printed somewhere Paloma can read it. The Q–12 shutter roll says when the room was sealed. Mara's tape says where she was at 18:15. Price's note and the generator poster both say to switch the dryer off before starting the engine.

## Testimony against records

- **Phoenix Wright: Ace Attorney** (Capcom). A witness gives a statement in short lines. You can press any line for more detail, or present a piece of evidence that contradicts it. A broken statement makes the witness revise the story, so each contradiction pushes the truth further out. *Source: [Game Developer on the series' design](https://www.gamedeveloper.com/design/phoenix-wright-ace-attorney).*

**Used here.** After the power comes back, June Bell gives her account of where Mara went, one statement at a time. The player can press her on any line, or hold up a record from the notebook. The shutter roll breaks her first account. Her second account, that Mara was asleep in her own bed by six, falls to Mara's tape. Bell then admits that Dr Okafor took Mara to the listening room. A wrong record gets an in-character answer and a thought that points toward the right kind of evidence.

## A voice that makes the place feel inhabited

- **Firewatch** (Campo Santo). Almost the whole game is a radio relationship with Delilah, a person you never see. Her voice turns an empty forest into a place with history, and she reacts to what you find. *Sources: [Wikipedia](https://en.wikipedia.org/wiki/Firewatch) and GamesBeat's coverage of the game.*

**Used here.** June Bell, the night nurse, is trapped in the Records night office. She speaks to Paloma first through the observation intercom, then through the hatch in her frosted booth, then on a walkie-talkie (**R**). Her shadow moves behind the glass. She knows Paloma's name, gives practical advice when asked, and has something to hide.

## Puzzles that follow from the world, not the designer

- **Ron Gilbert's puzzle dependency charts.** A good adventure chapter is a graph of small, logical goals. Each lock should have a key that makes sense in the world, and each key should be found before the lock matters. *Source: [Puzzle Dependency Charts, Grumpy Gamer](https://grumpygamer.com/puzzle_dependency_charts/).*
- **Bryce Covert, Adventure Game Designer's Handbook.** Use real-world logic, tell players their goal before they need to solve it, and make sure an object's use is guessable from what it is. *Source: [Adventure Game Designer's Handbook](https://brycecovert.github.io/adventure-game-designer-handbook/).*
- **Resident Evil and Resident Evil 0** (Capcom). A usability study of item puzzles found that players get stuck when an object's purpose is hidden or arbitrary, and move on happily when the world shows what it needs. *Source: [Game Developer, usability issues in Resident Evil and Resident Evil 0](https://www.gamedeveloper.com/design/usability-issues-resident-evil-and-resident-evil-0).*

**Used here.** Paloma now carries objects (**I**) and uses them on fittings (**E**). A spoon turns the slotted screws of a door release. An empty extinguisher breaks the fire point's glass to free a crowbar, and the crowbar forces a dead door along its track. Batteries from a child's tape player revive Bell's torch. The relay's fuse is in the dead engineer's hand. Dr Okafor's card opens the archive, and the archivist's keys open the drawer with Paloma's own bed number. Every fitting says what it needs when Paloma has nothing that fits, and a wrong object gets a specific reason.

## Hints that actually help

- **Professor Layton** (Level-5). Each puzzle has several hints of increasing strength. The first reframes the problem, and the last comes close to stating the answer. *Source: [Layton wiki, Hints](https://layton.fandom.com/wiki/Hints).*
- **Research on hint systems in puzzle games.** Players prefer hints that point at the next concrete action over hints that restate the goal. A hint should know where the player actually is. *Sources: Bugnet's article on hint system design (bugnet.io) and a hint-system study from the University of Washington's GRAIL lab (grail.cs.washington.edu).*

**Used here.** The objective line always names the next physical step. **H** offers three tiers: where to go, what to notice, and finally the exact keys to press. Bell gives in-character advice on the radio, and **Show me where** marks the route. The glasshouse benches still compute their last hint from the bench's saved settings.

## Full campaign design pass

- **Return of the Obra Dinn.** Lucas Pope grouped the larger mystery into incidents that can hold the player's interest on their own. Give each room a small question with its own evidence and payoff. Let the answer complicate the island's larger story. [Pope’s IGF interview](https://www.gamedeveloper.com/business/road-to-the-igf-lucas-pope-s-i-return-of-the-obra-dinn-i-)
- **Outer Wilds.** Alex Beachum uses found text to send players toward discoveries while also building characters and the world. The harbour log earns its space if the unnamed passenger matters later and the entry gives the player somewhere to look. [GDC slides on curiosity-driven exploration](https://media.gdcvault.com/GDC%2B2021/beachum_gdc_2021%281%29.pdf)
- **Her Story.** Sam Barlow's transcript prototype showed how an ordinary word in one account can lead to a different part of the story. Give Bell a specific claim the player can investigate and keep the relevant record near the conversation where it can be challenged. [Barlow interview](https://gamesbeat.com/sam-barlow-interview-making-interactive-movie-games-even-more-intricate/2/)
- **The Case of the Golden Idol.** Color Gray tested with people who had never seen the solution and tuned how much guidance the evidence gave them. At the island stations, reject an attempt with a usable distinction. In a blind session, ask which record prompted the next attempt. [Design interview](https://www.gamedeveloper.com/design/case-of-the-golden-idol) · [Playtesting follow-up](https://www.gamedeveloper.com/business/-the-case-of-the-golden-idol-i-used-frequent-testing-to-improve-its-mystery-solving)
- **What Remains of Edith Finch.** Ian Dallas describes the cannery sequence as a familiar action the player keeps performing even as another reality intrudes. Let the equipment do the dramatic work in recovery. Give the player a comparison to perform and let the result change what a familiar sound means. [Dallas interview](https://blog.playstation.com/?p=189932)
- **Firewatch.** Chris Remo examines which interactions express the player's relationship with Delilah and which depend on conventional challenge. Let the act of freeing the woman in recovery do some of the work of earning her trust. Leave room for silence after the photograph changes hands. [GDC talk](https://www.youtube.com/watch?v=RVFyRV43Ei8)
- **Ron Gilbert.** Make the immediate goal legible, seed required facts before the puzzle and avoid irrecoverable mistakes. The critical path should tolerate finding a tool or record ahead of its fitting. Optional preparation for an ending should stay recoverable until commitment. [Why Adventure Games Suck](https://grumpygamer.com/why_adventure_games_suck/)
- **Layered hints and onboarding.** Valve tested prerequisite Portal interactions in isolation before combining them. Apply the same progression to help. Start with a question, point to the missing source, show how to apply it, and give the next action on request. Test the opening with people who have never seen the controls. [Valve’s Portal teaching and playtesting account](https://media.gdcvault.com/GD_Mag_Archives/GDM_January_2008.pdf) · [GDC slides on playtesting questions](https://media.gdcvault.com/gdc2024/Slides/GDC%2Bslide%2Bpresentations/Souki_Francisco_Too-Much-Playtesting.pdf)
- **Twist and game feel.** The narrative-design talk on Alan Wake 2 uses mechanics to carry authored exposition. Make earlier details usable at the recorder, where the player can reinterpret them. Richard Rouse's feedback examples make a parallel point about controls. Confirm a successful action immediately, with a visible response as well as sound. Measure stopping distance and sample frame times before judging feel. [GDC on making linear story playable](https://gdcvault.com/play/1034358/Making-Linear-Story-Playable-The) · [GDC slides on player feedback](https://media.gdcvault.com/gdc2016/Presentations/Rouse_Richard_RulesOfTheGame.pdf)
- **Return to Monkey Island.** The on-demand book escalates from gentle prompts to explicit instructions. Keep the answer tier optional, and use the current evidence and machine state so the first prompt can address the actual obstacle. [Designer interview](https://arstechnica.com/gaming/2022/04/in-rare-interview-monkey-island-designers-tell-ars-about-long-awaited-return/) · [Hint book demonstration](https://www.youtube.com/watch?v=vBTO8nvAZto)
