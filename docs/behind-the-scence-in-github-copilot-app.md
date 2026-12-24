# Behind the scenes in the GitHub Copilot app

GitHub Copilot drew every sprite in **Oborozuki Battle**. It also wrote the code that moves them and the tests that check them. What it couldn't always tell was when a drawing looked wrong. That took human review, usually a screenshot marked up in red pen.

This is how our two heroes and two bosses got from first draft to finished game, all in one Copilot conversation.

## Main character, Ren: four frames weren't enough

Ren, the Swordman, came first. Copilot drew him a sheet with four frames for each action, and as still pictures they looked fine. Then we pressed Play. His scarf streamed behind him, but his legs never finished a stride.

The human review was one line:

> i think 4 frame per action is to small. for example runing sprite is not complete.

| First sheet: 4 frames per action | Second try: 12-frame run |
|:---:|:---:|
| ![Ren's first sprite sheet, with four poses each for idle, run, slash and spin](screenshots/ren-first-sheet.png) | ![Ren running through a full stride with his scarf trailing behind him](screenshots/ren-run.gif) |

With 12 frames, his back foot lifts, passes under him and lands in front. Twelve frames per action became the standard for Ren and our second hero, Sumire the Magician, and later for the final boss.

## First boss, the Moth Queen: a red arrow

The Moth Queen's beam worked. It hit where the warning line said it would, and it did the right damage. But it came out of the air below her while she stared at the camera.

This time the human review was a drawing on top of a screenshot. One arrow runs from her chest to Ren, and the marks above her show which way she should turn.

![Screenshot of the Moth Queen facing the camera, with red arrows drawn from her chest toward Ren](screenshots/queen-human-review.jpg)

Copilot drew her a new set of aiming frames and moved the start of the beam to her chest. To check the result, it ran the attack in Godot and [took a screenshot every nine ticks](../tests/shots.gd), with Ren on her left and then on her right.

![Six test screenshots of the Moth Queen turning toward Ren, charging and firing from her chest, to the left and to the right](screenshots/queen-review.jpg)

Read each row from left to right. She turns first, the light builds at her chest, and only then does she fire. An [automated test](../tests/run.gd) now checks that she's facing the hero before the warning line appears and that the beam starts at her chest.

## Final boss, the Nine-Tailed Fox: 276 frames to get right

The final boss fights as a fox, then as a priestess called Tsukiyo. Her first version had only one or two drawings per action, so next to the heroes she looked stiff. Matching their 12 frames meant 144 for the fox and 132 for Tsukiyo.

That's a lot of art to throw away if the character changes from one sheet to the next. So Copilot started with four test sheets, including one for the Moth Queen's new aim, and checked that everyone still looked like themselves.

![The GitHub Copilot app after generating four test sheets: two of the fox, one of the Moth Queen and one of Tsukiyo](screenshots/final-boss-sprite-generation.png)

They did, so it generated the rest in batches. The characters stayed consistent. The mistakes that remained were smaller, and harder to spot.

## The most useful human review was a red mark in sprite generation

In this move, Tsukiyo lifts her bell over her head. Look for her left arm.

![Tsukiyo's 12-frame bell raise, with her missing left arm outlined in red on nine frames and the staff circled on another](screenshots/tsukiyo-human-review.png)

Her hand is on the staff, but the arm below it is missing, hidden behind her hair. It's wrong in nine frames in a row, so it looks consistent, and that makes it easy to miss. The reviewer outlined where the arm should be in each one:

> red mark - mark the wrong image. as we should see left arm in front of the face

Copilot redrew the sheet. The arm was back, but the staff in the third frame, already circled once, was still bent in two. That got a red cross and two words: "fix this". Later, a takeoff frame got the same.

| | Marked by the reviewer | In the game |
|:---|:---:|:---:|
| **Round 1**<br>The missing arm | ![Tsukiyo with a red outline where her left arm should be](screenshots/tsukiyo-arm-before.png) | ![Tsukiyo with her left arm and sleeve in front of her hair](screenshots/tsukiyo-arm-after.png) |
| **Round 2**<br>The bent staff | ![Tsukiyo holding a staff that bends in the middle, crossed out in red](screenshots/tsukiyo-raise-before.png) | ![Tsukiyo holding one straight staff in both hands](screenshots/tsukiyo-raise-after.png) |
| **Round 3**<br>The awkward takeoff | ![Tsukiyo leaning forward with a short staff behind her, crossed out in red](screenshots/tsukiyo-takeoff-before.png) | ![Tsukiyo leaping with the staff held overhead in both hands](screenshots/tsukiyo-takeoff-after.png) |

None of these would have failed a test. The game ran, the attacks landed and the timing was right. It took a person to look at the picture and say no.

![Tsukiyo throwing a blade of moonlight in the finished game](screenshots/tsukiyo.jpg)

## Making a game with GitHub Copilot? Here's what to review yourself

- **Watch it move.** A sprite sheet can look fine until you press Play. Ren's did.
- **Draw on the picture.** An arrow or a circle shows Copilot exactly what to fix, even when your message is only "fix this".
- **Check a small batch first.** Make sure the character looks the same on every sheet before you ask for the rest. We started with four.
- **Decide what looks right, then add a test.** A test can check where the beam starts. Only you can say whether it looks good.

[Play Oborozuki Battle](../README.md#download-and-play)
