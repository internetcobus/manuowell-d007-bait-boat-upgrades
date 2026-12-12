# Ground-station mast mounts

Printed mounts that put the ground-station Pi and the SiK radio on a 25 mm metal tent pole (ground spike). Background: [docs/05-ground-station-pi.md](../../docs/05-ground-station-pi.md).

Status 2026-12-11: the clamp back half is printed and fits the pole; the other parts are being printed, fit not yet reported.

| Part | File | Print | Notes |
|---|---|---|---|
| Clamp back half (print 3) | `stl/clamp_back.stl` | split face on the bed | 56 x 30 x 18 mm, about 10 g. Closes every clamp. |
| Pi tray | `stl/pi_tray.stl` | as exported, plate on the bed | 120 x 113 x 34 mm. Corner posts for the 95 x 90 x 74 mm box, slots for a 20 mm strap, drain holes. |
| Pi roof | `stl/pi_roof.stl` | as exported (already upside down) | 145 x 134 x 33 mm. 25 mm overhang, drip lip, mounted with an air gap above the box. |
| Radio top | `stl/radio_top.stl` | as exported (lying on its back) | 84 x 137 x 61 mm as printed. Clamps at the very top of the pole; the radio (25 x 47 x 11.5 mm) stands upright in an open channel, back against the spine, label to the front, USB plug down. Solid roof with drip lips. The radio goes in with its antenna on: antenna up through the 14.5 mm hole (stretched 3 mm to the front so the radio can pass the ledge), then a 20 mm hook-and-loop strap in the groove holds it. The antenna nut cannot be reached once fitted; Cobus chose the cover over the access. |

- Source: `mast_mount.scad` (parametric; `part = "assembly"` shows everything on the pole). Pictures in `renders/`.
- Material: ABS in a light colour. No supports on any part.
- Hardware per clamp: 2 x M5 x 20 socket cap screws and 2 x M5 nuts. Heads go in the back half, nuts drop into the slots of the front half.
- The clamp is drawn for a 25.0 mm pole with a 1.5 mm gap between the halves. **Print one back half first and hold it on the pole** before printing the large parts; change `pole_d` if it rocks or does not seat.
- Radio top, second version (2026-12-12, after the first print): pocket lengthened for the 47 mm radio, antenna hole moved to the corner where the jack is (6.5 mm from the side edge and from the back face, from `measure/radio_top_view_cobus.jpg` and `measure/radio_side_view_cobus.jpg`), roof made solid and larger. Still to confirm on the print: the 2 mm ledge clears the USB plug (`ledge_d`) and 55 mm is enough room under the radio (`plug_room`).
- The Pi goes low (chest height), the radio at the top with its antenna above the end of the metal pole, and at least 0.5 m between them.
