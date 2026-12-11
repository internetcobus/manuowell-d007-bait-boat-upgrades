// Ground-station mast mounts: Pi tray, Pi roof and the common clamp half
// ======================================================================
//
// WHY
// The ground SiK radio and its Raspberry Pi bridge go on a 25 mm metal tent
// pole on a ground spike, so the antenna stands high (range over water) and
// the phone stays in the hand.
//
//   * The Pi (with its battery HAT, in Cobus's own box) is the heavy part, so
//     it sits LOW on the pole at about chest height: stable, reachable, and
//     more than 0.5 m from the 1 W radio, which would otherwise disturb it.
//   * The radio goes at the very TOP, standing upright above the end of the
//     pole: antenna up (metal beside a whip antenna spoils it), USB plug down.
//     It runs hot (69 to 76 C on the bench), so its cradle is open at the
//     front with a window behind, under a small roof. See measure/radio_cobus.jpg.
//   * A roof over the Pi box keeps sun and rain off. Heat is the bigger risk:
//     the Pi reached its soft temperature limit on the bench, so the roof
//     stands clear of the box with an open air gap, and nothing is sealed.
//
// HOW IT GOES TOGETHER
// Every accessory carries its own FRONT clamp half. One plain BACK half
// (print three) closes each clamp with two M5 x 20 bolts: heads in the back
// half, nuts dropped into slots in the front half. Slide a clamp up or down
// the pole to set heights.
//
// PRINT (ABS, light colour)
//   clamp_back : flat on its split face, no supports.
//   pi_tray    : as drawn, plate on the bed, no supports.
//   pi_roof    : UPSIDE DOWN (the file exports it already flipped), plate on
//                the bed, no supports.
//   radio_top  : lying on its BACK (exported that way), no supports. The half
//                bore prints as an arch.
//
// Units: mm. Pole axis = Z, split plane = XZ, accessories on +Y.

part = "assembly";   // "assembly" | "clamp_back" | "pi_tray" | "pi_roof" | "radio_top"

// ---- pole -----------------------------------------------------------------
pole_d      = 25.0;  // VERIFY: Cobus, 2026-12-11 "25 mm diameter metal" (a 1 inch pole would be 25.4)
pole_clear  = 0.3;   // on the diameter; the split gap takes up the rest
split_gap   = 1.5;   // open gap between the halves, so the bolts can pinch 24.5 to 26 mm poles

// ---- clamp ----------------------------------------------------------------
clamp_wall  = 6.0;   // plastic outside the bore, front and back
clamp_h     = 30;    // height of a clamp half
clamp_w     = 56;    // width across the two bolts
bolt_x      = 20;    // bolt centres, either side of the pole
bolt_d      = 5.5;   // M5 clearance
bolt_len    = 20;    // M5 x 20 socket cap screw (same as the rod-stand clamps)
head_d      = 9.5;   // counterbore for the Ø8.5 cap head
nut_af      = 8.4;   // slot for an 8.0 mm across-flats M5 nut
nut_t       = 5.0;   // slot thickness for a 4 to 4.7 mm thick nut
seat_t      = 6.0;   // plastic under the bolt head, and between the split face and the nut

// ---- Pi box and tray --------------------------------------------------------
box_w       = 95;    // VERIFY: Cobus, 2026-12-11 (across, tangent to the pole)
box_l       = 90;    // VERIFY: Cobus, 2026-12-11 (pointing away from the pole)
box_h       = 74;    // VERIFY: Cobus, 2026-12-11
box_clear   = 0.75;  // each side
tray_t      = 4.0;   // tray plate
post_t      = 3.0;   // corner posts
post_leg    = 14;    // length of each leg of a corner post
post_h      = 12;    // corner post height (cable hole in the box side stays clear)
strap_w     = 22;    // slot for a 20 mm hook-and-loop strap over the box
strap_t     = 3.5;
vent_d      = 8;     // drain and air holes under the box

// ---- Pi roof ----------------------------------------------------------------
roof_t      = 3.0;
roof_over   = 25;    // overhang past the box, left, right and front
roof_lip    = 6;     // drip lip, pointing down
roof_lip_t  = 2.0;

// ---- radio (YRRC 433 MHz 1000 mW SiK, see measure/radio_cobus.jpg) -----------
radio_w     = 25;    // VERIFY: Cobus, 2026-12-11
radio_l     = 42;    // VERIFY: Cobus, 2026-12-11 (body only; antenna jack at one end, USB at the other)
radio_t     = 11.5;  // VERIFY: Cobus, 2026-12-11
radio_clear = 0.4;   // each side
plug_room   = 55;    // VERIFY: room under the radio for the USB plug and the cable's bend
spine_t     = 4.0;   // back plate the radio lies against
wall_t      = 2.5;   // side walls of the channel
wall_d      = 8;     // side wall depth: the radio stands 3.5 mm proud, so the cable ties press it home
ledge_d     = 2.0;   // VERIFY: ledge under the radio's back edge; must clear the USB plug's moulding
ant_slot_w  = 16;    // VERIFY: slot in the roof for the antenna connector (about 12 mm at the hinge)
top_roof_hx = 40;    // half width of the radio's roof
top_roof_y  = 50;    // how far the roof reaches forward from the split plane
tie_w       = 4.5;   // grooves for two cable ties round the radio and spine

$fn = 96;
eps = 0.01;

// ---- derived ----------------------------------------------------------------
bore_r   = (pole_d + pole_clear) / 2;
y_split  = split_gap / 2;               // near face of a half
y_face   = bore_r + clamp_wall;         // far face of a half
box_y0   = y_face + 1;                  // box starts 1 mm off the clamp
tray_hx  = box_w / 2 + box_clear + post_t + 2 + strap_t + 3;   // half width of the tray
tray_y1  = box_y0 + box_l + box_clear + post_t;
roof_hx  = box_w / 2 + roof_over;
roof_y1  = box_y0 + box_l + roof_over;
nut_y0   = y_split + seat_t;            // nut slot, near face

// ---- checks -----------------------------------------------------------------
assert(bolt_x - head_d / 2 - bore_r >= 2,   "bolt head pocket too close to the bore");
assert(clamp_w / 2 - bolt_x - nut_af / 2 >= 3, "nut slot too close to the clamp's outer wall");
assert(nut_y0 + nut_t <= y_face - 1.5,       "nut slot breaks out of the clamp face");
// bolt must reach through the nut: head seat .. far face of the nut
assert(bolt_len >= 2 * seat_t + split_gap + 4.7, "bolt too short to pass through the nut");
assert(bolt_len <= seat_t + split_gap + (y_face - y_split), "bolt would stick out of the front face");

// ---- clamp halves -------------------------------------------------------------
module bore(h) { translate([0, 0, -eps]) cylinder(r = bore_r, h = h + 2 * eps); }

// bolt holes along Y at height zb
module bolt_holes(zb) {
    for (sx = [-1, 1]) translate([sx * bolt_x, 0, zb]) rotate([90, 0, 0])
        cylinder(d = bolt_d, h = 4 * y_face, center = true);
}

// back half: plain, bolt heads counterbored from the back face
module clamp_back() {
    difference() {
        translate([-clamp_w / 2, -y_face, 0]) cube([clamp_w, y_face - y_split, clamp_h]);
        bore(clamp_h);
        bolt_holes(clamp_h / 2);
        for (sx = [-1, 1]) translate([sx * bolt_x, -(y_split + seat_t), clamp_h / 2]) rotate([90, 0, 0])
            cylinder(d = head_d, h = y_face);
    }
}

// front half body from z0 to z0+h; nut slots open towards open_dir (+1 = up, -1 = down)
module clamp_front(z0, h, zb, open_dir) {
    difference() {
        translate([-clamp_w / 2, y_split, z0]) cube([clamp_w, y_face - y_split, h]);
        bolt_holes(zb);
        for (sx = [-1, 1]) {
            zlo = open_dir > 0 ? zb - nut_af * 0.58 : z0 - eps;
            zhi = open_dir > 0 ? z0 + h + eps       : zb + nut_af * 0.58;
            translate([sx * bolt_x - nut_af / 2, nut_y0, zlo]) cube([nut_af, nut_t, zhi - zlo]);
        }
    }
}

// ---- Pi tray --------------------------------------------------------------------
// box from (x1,y1) to (x2,y2) in any order, standing on z = 0
module slab(x1, x2, y1, y2, h) {
    translate([min(x1, x2), min(y1, y2), 0]) cube([abs(x2 - x1), abs(y2 - y1), h]);
}

// L-shaped post hugging one corner of the box from outside (sx, sy = which corner)
module corner_post(sx, sy) {
    xi = sx * (box_w / 2 + box_clear);                                   // inner faces
    yi = sy > 0 ? box_y0 + box_l + box_clear : box_y0 - box_clear;
    h  = tray_t + post_h;
    slab(xi, xi + sx * post_t, yi + sy * post_t, yi - sy * post_leg, h);   // leg along the side
    slab(xi + sx * post_t, xi - sx * post_leg, yi, yi + sy * post_t, h);   // leg along the end
}

module pi_tray() {
    zb = tray_t + clamp_h / 2;
    difference() {
        union() {
            // plate, running under the clamp half so the joint is the clamp's whole footprint
            translate([-tray_hx, y_split, 0]) cube([2 * tray_hx, tray_y1 - y_split, tray_t]);
            clamp_front(0, tray_t + clamp_h, zb, 1);
            // an L post at each corner of the box; the sides between them stay open
            for (sx = [-1, 1]) { corner_post(sx, 1); corner_post(sx, -1); }
        }
        bore(tray_t + clamp_h);
        // strap slots, either side, at mid length of the box
        for (sx = [-1, 1])
            translate([sx * (box_w / 2 + box_clear + post_t + 2 + strap_t / 2) - strap_t / 2,
                       box_y0 + box_l / 2 - strap_w / 2, -eps])
                cube([strap_t, strap_w, tray_t + 2 * eps]);
        // drain / air holes under the box
        for (ix = [-1, 0, 1], iy = [0, 1, 2])
            translate([ix * box_w * 0.3, box_y0 + box_l * (0.2 + 0.3 * iy), -eps])
                cylinder(d = vent_d, h = tray_t + 2 * eps);
    }
}

// ---- Pi roof (drawn as used: plate on top, clamp below) ---------------------------
module pi_roof() {
    zb = clamp_h / 2;
    difference() {
        union() {
            clamp_front(0, clamp_h + roof_t, zb, -1);
            translate([-roof_hx, y_split, clamp_h]) cube([2 * roof_hx, roof_y1 - y_split, roof_t]);
            // drip lip on the left, right and front edges
            translate([-roof_hx, y_split, clamp_h - roof_lip]) cube([roof_lip_t, roof_y1 - y_split, roof_lip]);
            translate([roof_hx - roof_lip_t, y_split, clamp_h - roof_lip]) cube([roof_lip_t, roof_y1 - y_split, roof_lip]);
            translate([-roof_hx, roof_y1 - roof_lip_t, clamp_h - roof_lip]) cube([2 * roof_hx, roof_lip_t, roof_lip]);
        }
        bore(clamp_h + roof_t);
    }
}

// ---- radio top (drawn as used: clamp at the very top of the pole) -------------------
radio_z0 = clamp_h + plug_room;                  // underside of the radio
roof_z   = radio_z0 + radio_l + 2;               // underside of the radio's roof
chan_hx  = radio_w / 2 + radio_clear;            // inside half width of the channel
spine_y1 = y_split + spine_t;                    // face the radio lies against
ant_y    = spine_y1 + 0.25 + radio_t / 2;        // antenna axis

assert(chan_hx + wall_t <= bolt_x - nut_af / 2, "channel wall covers a nut slot");

module radio_top() {
    zb = clamp_h / 2;
    difference() {
        union() {
            clamp_front(0, clamp_h, zb, 1);
            // spine and side walls: a U channel from the clamp up to the roof; the cable runs down inside it
            translate([-(chan_hx + wall_t), y_split, clamp_h - eps])
                cube([2 * (chan_hx + wall_t), spine_t, roof_z - clamp_h + eps]);
            for (sx = [-1, 1]) translate([sx > 0 ? chan_hx : -(chan_hx + wall_t), y_split, clamp_h - eps])
                cube([wall_t, spine_t + wall_d, roof_z - clamp_h + eps]);
            // ledge the radio stands on (back edge only, so the USB plug passes in front of it)
            translate([-chan_hx - eps, spine_y1 - eps, radio_z0 - 3]) cube([2 * chan_hx + 2 * eps, ledge_d + eps, 3]);
            // roof
            translate([-top_roof_hx, y_split, roof_z]) cube([2 * top_roof_hx, top_roof_y - y_split, roof_t]);
        }
        bore(clamp_h);
        // antenna slot in the roof, open to the front so the radio goes in with its antenna on
        translate([0, ant_y, roof_z - eps]) {
            cylinder(d = ant_slot_w, h = roof_t + 2 * eps);
            translate([-ant_slot_w / 2, 0, 0]) cube([ant_slot_w, top_roof_y, roof_t + 2 * eps]);
        }
        // air window behind the radio
        translate([-radio_w * 0.3, y_split - eps, radio_z0 + 6]) cube([radio_w * 0.6, spine_t + 2 * eps, radio_l - 12]);
        // cable tie grooves round the channel
        for (z = [radio_z0 + 8, radio_z0 + radio_l - 8 - tie_w], sx = [-1, 1])
            translate([sx > 0 ? chan_hx + wall_t - 1 : -(chan_hx + wall_t) - eps, y_split - eps, z])
                cube([1 + eps, spine_t + wall_d + 2 * eps, tie_w]);
    }
}

// ---- output ---------------------------------------------------------------------
if (part == "clamp_back") {
    // split face down on the bed
    translate([0, 0, -y_split]) rotate([-90, 0, 0]) clamp_back();
} else if (part == "pi_tray") {
    pi_tray();
} else if (part == "pi_roof") {
    // flipped: roof plate on the bed
    translate([0, 0, clamp_h + roof_t]) rotate([0, 180, 0]) pi_roof();
} else if (part == "radio_top") {
    // lying on its back: split face and spine on the bed
    translate([0, 0, -y_split]) rotate([90, 0, 0]) radio_top();
} else {
    gap_above_box = 25;                         // air gap between the box and the roof
    pi_roof_z = tray_t + box_h + gap_above_box - clamp_h;
    top_z = 420;                                // shortened for the picture: really 1 m or more above the Pi
    color("silver") translate([0, 0, -120]) cylinder(d = pole_d, h = 120 + top_z + clamp_h);
    color("orange") translate([0, 0, top_z]) radio_top();
    color("orange") translate([0, 0, top_z]) clamp_back();
    color("dimgray", 0.7) translate([-radio_w / 2, spine_y1 + 0.25, top_z + radio_z0]) cube([radio_w, radio_t, radio_l]);
    color("black") translate([0, ant_y, top_z + radio_z0 + radio_l]) { cylinder(d = 10, h = 30); translate([0, 0, 30]) cylinder(d = 13, h = 170); }
    color("black") translate([-6, spine_y1 + 2.5, top_z + radio_z0 - 32]) cube([11, 7, 32]);
    color("gold") pi_tray();
    color("gold") translate([0, 0, tray_t]) clamp_back();
    color("dimgray", 0.55) translate([-box_w / 2, box_y0, tray_t]) cube([box_w, box_l, box_h]);
    color("white") translate([0, 0, pi_roof_z]) pi_roof();
    color("white") translate([0, 0, pi_roof_z]) clamp_back();
}
