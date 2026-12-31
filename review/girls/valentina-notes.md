# Valentina · gown shape

Approximate pixel ratios below compare the outfit sheet and crops with the matching game views. Tier 1 is the peplum. Make these cuts for Valentina only. Find `t` calls in `art/valentina_dress.py` and `Tailor` methods in `art/tailor.py`.

1. **Shorten the peplum over the knees.** Just left of the bow, the first gold edge falls 15% of the knot-to-floor distance in the art (117/805). Ours falls 33% (247/755). In `Tailor.skirt`, raise `drops[1]` from 13.3% to 7.5% of `long.max()`. Bring tier 2 up with it.

2. **Deepen the folds.** On tier 2 in back, the gold dips half a wave width in the art (82/165). Ours dips a third (45/145). In `Tailor.skirt.ruffle`, increase the satin `sin(lean)` multiplier along `N` from 0.95 to 1.25 on tiers 2–6. Keep the sideways tuck unchanged.

3. **Round the overlapping tiers.** Below the bow, the art shows 1.3 peplum drops of tier 2 (150/117). Ours shows 0.6 (145/247). In `Tailor.skirt`, raise `drops[2:6]` from 28, 44, 61.3 and 80% to 22, 39, 58 and 78% of the longest drop. Tuck tiers 2–6 farther under the preceding lip. Start satin 0.035 m above `d0`, up from 0.020 m. Increase their outward `belly` sine term from 0.030 to 0.042 m.

4. **Show bunches of net.** Left of the short ribbon, net below tier 3 fills two thirds of the next gap in the art (140/210). Ours fills a sixth (18/110). In `ruffle`, extend the net past the satin from 0.035 to 0.075 m in patches on tiers 2–6, before clipping. Add `0.040 × v × smooth(sin(7 × full), 0, 1)` to the numerator of `k`. Keep the 0.008 m ripple. Blend the tulle cap from 1.06 at `b = 0.55` to 1.12 at the rear.

5. **Lengthen and spread the train.** In profile, the train beyond the planted heel spans 1.27 sash-to-floor drops in the art (348/275). Ours spans 1.02 (530/520). In `t.skirt`, increase the `b ** 2.2` coefficient in `reach` from 0.74 to 0.90 m. This adds 0.16 m behind her. In back, the lower third spans 2.2 peplum widths in the art (1050/480). Ours spans 2.0 (990/505). Raise the `b` coefficient in `width` from 0.17 to 0.22 m. Each side moves 0.033 m outward at `b = 0.75`.

6. **Lift the floor curls.** The centre arch of the last back hem rises 31% of its span in the art (50/160). Ours rises 23% (32/140). In the `ruffle` floor clamp, increase the satin multiplier of `(sin(lean) + 1) × v` from 0.010 to 0.020 m. This raises the minimum crest height by 0.020 m. Leave valleys and net down.

7. **Clear the knee opening.** In profile, plain lining fills almost none of the gap from front frill to floor in the art. Ours fills about two thirds (225/350). In `Tailor.skirt`, shorten the lining from 92% to 60% of the drop at each flank (`b = 0.50`). Blend back to 92% at 0.25 and 0.75. Use the same drop for `flare`.

8. **Sharpen the lapels.** The near notch cuts about 35% into the line between collar tips in the art (90/262). Ours cuts 12% (7/59). In `t.collar`, pull the 0.98 rad notch inward from 0.075 to 0.058 m. Keep both peaks.

9. **Cut a V at the nape.** The lower collar edge dips a third of the back neck width in the art (26/75). Ours dips 6% (7/115). In `t.bodice`, blend the rear offset from −0.015 m at 2.55 rad to +0.020 m at π on both sides. Raise the `t.collar` height at 3.15 rad from 0.042 to 0.077 m to keep the top standing.

10. **Shorten the bodice front.** Brooch centre to sash top measures half the rise from brooch to highest collar tip in the art (40/80). Ours measures two thirds (95/140). In `t.bodice`, deepen the front dip from 0.090 to 0.103 m. The V and brooch move 0.013 m down the chest.

11. **Flatten the loops and fill out the sash.** In back, the band is half a loop high in the art (37/80). Ours is a third (25/82). Increase `t.sash` half-width from 0.022 to 0.025 m. In `Tailor.bow`, reduce the sine coefficient in loop `wide` from 0.030 to 0.023 m. Keep the span.

12. **Separate the ribbon ends.** The short fork falls 29% of the knot-to-floor drop in the art (235/805). Ours falls 46% (350/755) and crosses the tail. In `Tailor.bow`, change the endpoint of `k` from `0.41 + 0.07 × side` to `0.32 + 0.14 × side`. Shorten the ends from 34% and 48% of the drape to 18% and 46%.

**Triangle cost** — 0 added if you keep the row counts and reuse each strip’s original `m = int(L[-1] / step)` for the recut and its cord.
