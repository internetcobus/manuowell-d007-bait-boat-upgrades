# Ground-station mast mounts

Printed mounts that put the ground-station Pi and the SiK radio on a 25 mm metal tent pole (ground spike). Background: [docs/05-ground-station-pi.md](../../docs/05-ground-station-pi.md).

Status 2026-12-11: the clamp back half is printed and fits the pole; the other parts are being printed, fit not yet reported.

| Part | File | Print | Notes |
|---|---|---|---|
| Clamp back half (print 3) | `stl/clamp_back.stl` | split face on the bed | 56 x 30 x 18 mm, about 10 g. Closes every clamp. |
| Pi tray | `stl/pi_tray.stl` | as exported, plate on the bed | 120 x 113 x 34 mm. Corner posts for the 95 x 90 x 74 mm box, slots for a 20 mm strap, drain holes. |
| Pi roof | `stl/pi_roof.stl` | as exported (already upside down) | 145 x 134 x 33 mm. 25 mm overhang, drip lip, mounted with an air gap above the box. |
| Radio top | `stl/radio_top.stl` | as exported (lying on its back) | 80 x 132 x 49 mm as printed. Clamps at the very top of the pole; the radio stands upright in an open channel, antenna up through a slot in its roof, USB plug down. Two cable ties hold the radio. |

- Source: `mast_mount.scad` (parametric; `part = "assembly"` shows everything on the pole). Pictures in `renders/`.
- Material: ABS in a light colour. No supports on any part.
- Hardware per clamp: 2 x M5 x 20 socket cap screws and 2 x M5 nuts. Heads go in the back half, nuts drop into the slots of the front half.
- The clamp is drawn for a 25.0 mm pole with a 1.5 mm gap between the halves. **Print one back half first and hold it on the pole** before printing the large parts; change `pole_d` if it rocks or does not seat.
- Radio top, to check on the first print: the 2 mm ledge under the radio must clear the USB plug's moulding (`ledge_d`), the 16 mm roof slot must pass the antenna connector (`ant_slot_w`), and 55 mm under the radio must be enough for the plug and the cable's bend (`plug_room`). Photo of the radio: `measure/radio_cobus.jpg`.
- The Pi goes low (chest height), the radio at the top with its antenna above the end of the metal pole, and at least 0.5 m between them.
