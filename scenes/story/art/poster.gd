class_name Poster
extends RefCounted
## Screenprint drawing kit: flat inks, hatching, paper. Everything is drawn in
## code onto one CanvasItem, from inside its _draw():
##
##   var art := Poster.new()      # keep it in a member; people, trains and scenes
##   art.ci = self                # only work while their Poster is alive
##   art.t += delta               # moves everything; hold it still for a still
##   art.scenes.draw(&"sierra")
##
## Every view is invented scenery unless a card's own text says otherwise.
## Lay grain.gdshader over the finished screen for the paper tooth.

const INK := Color("241f1b")
const PAPER := Color("ede4d3")
const RED := Color("a8401f")
const AMBER := Color("d9a640")
const CREAM := Color("f6e6bf")
const DEEP := Color("14282c")
const TEAL := Color("27444c")
const MID := Color("41666d")
const PALE := Color("6f8f90")
const WATER := Color("3f8796")
const SKIN := Color("dba982")
## Dutch, Mateo, Finn.
const SHIRTS: Array[Color] = [Color("5f7f99"), Color("9a5b3c"), Color("6d8a55")]

## Scenes fill this space.
const SIZE := Vector2(1280, 720)

var ci: CanvasItem                 ## where to draw
var t := 0.0                       ## seconds; drives all movement
var off := Vector2.ZERO            ## shifts a drawing; call home() after changing it
var display: Font = preload("res://assets/fonts/LeagueGothic.ttf")
var body: Font = preload("res://assets/fonts/ZillaSlab.ttf")
var people := PosterPeople.new(self)
var trains := PosterTrain.new(self)
var scenes := PosterScenes.new(self)


# ------------------------------------------------------------------ inks and shapes

## Repeatable noise, 0 to 1: the same n always gives the same answer.
func h(n: float) -> float:
	return fposmod(sin(n * 127.1) * 43758.5453, 1.0)


func rect(x: float, y: float, w: float, hh: float, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, hh), c)


func line(a: Vector2, b: Vector2, c: Color, w := 3.0) -> void:
	ci.draw_line(a, b, c, w)


func dot(p: Vector2, r: float, c: Color) -> void:
	ci.draw_circle(p, r, c)


func poly(pts: PackedVector2Array, c: Color) -> void:
	ci.draw_colored_polygon(pts, c)


# ------------------------------------------------------------------ lettering

## One line of type with its baseline at p. w is the width to centre in.
func text(p: Vector2, s: String, size: int, c: Color, w := 0.0, center := false, serif := false) -> void:
	var f := body if serif else display
	if center:
		p.x += (w - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


## Largest headline size that fits the width.
func headline(p: Vector2, s: String, size: int, c: Color, w: float, center := true) -> int:
	while size > 20 and display.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w:
		size -= 2
	text(p, s, size, c, w, center)
	return size


## Wrapped serif text. Returns its height; draws only when asked.
func para(p: Vector2, s: String, size: int, c: Color, w: float, draw := true) -> float:
	if draw:
		ci.draw_multiline_string(body, p + Vector2(0, body.get_ascent(size)), s, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, c)
	return body.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, size).y


# ------------------------------------------------------------------ paper and scenery

## A card with a printed border.
func paper(r: Rect2) -> void:
	ci.draw_rect(r.grow(9), INK)
	ci.draw_rect(r, PAPER)
	ci.draw_rect(r.grow(-8), INK, false, 2.0)


## Flat sky with slowly turning rays. rad 0 leaves out the sun itself.
func sky(base: Color, ray: Color, sun: Vector2, rad: float, disc := CREAM) -> void:
	rect(0, 0, 1280, 720, base)
	for i in range(0, 28, 2):
		var a := i * TAU / 28.0 + 0.05 + t * 0.006
		poly([sun, sun + Vector2.from_angle(a) * 1700, sun + Vector2.from_angle(a + TAU / 28.0) * 1700], ray)
	if rad > 0.0:
		dot(sun, rad, disc)


## Woodcut mountains: lit faces on one side, strokes on the other. sd varies them.
func ridge(base: float, amp: float, sx: float, sd: float, dark: Color, lit: Color) -> void:
	var pts: Array[Vector2] = []
	var n := int(1280.0 / sx) + 3
	for i in n:
		pts.append(Vector2((i - 1) * sx + h(i + sd) * sx * 0.5, base - amp * (h(i * 2.3 + sd) if i % 2 == 0 else h(i + sd * 3.0) * 0.35)))
	for i in n - 1:
		poly([pts[i], pts[i + 1], Vector2(pts[i + 1].x, 720), Vector2(pts[i].x, 720)], dark)
	for i in n - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := b.y - a.y
		if d > 8.0:
			poly([a, b, b + Vector2(-sx * 0.25, d * 0.5), a + Vector2(sx * 0.12, d * 0.75)], lit)
		else:
			# woodcut strokes on the shaded side
			for k in 7:
				var p := a.lerp(b, (k + 0.6) / 7.5) + Vector2(0, 7)
				line(p, p + Vector2(-5, 12 + absf(d) * 0.3 * (k + 1) / 7.0), dark.darkened(0.22), 2.0)


## Rolling ground down to the bottom edge. wl: wavelength, ph: where it starts.
func hills(y: float, amp: float, wl: float, ph: float, c: Color, stroke: Color) -> void:
	var x := 0.0
	while x < 1280.0:
		var a := y - amp * sin(x / wl + ph) - amp * 0.4 * sin(x / wl * 2.3 + ph)
		var b := y - amp * sin((x + 20) / wl + ph) - amp * 0.4 * sin((x + 20) / wl * 2.3 + ph)
		poly([Vector2(x, a), Vector2(x + 20.5, b), Vector2(x + 20.5, 720), Vector2(x, 720)], c)
		if int(x / 20) % 2 == 0:
			line(Vector2(x + 6, a + 12), Vector2(x - 4, a + 30 + h(x) * 26), stroke, 2.0)
		x += 20.0


## Trees stand at (x, y), s high.
func pine(x: float, y: float, s: float, c := DEEP) -> void:
	for k in 4:
		var ty := y - s + k * s * 0.24
		var w := s * (0.1 + k * 0.085)
		poly([Vector2(x, ty - s * 0.2), Vector2(x + w, ty + s * 0.2), Vector2(x - w, ty + s * 0.2)], c)


func oak(x: float, y: float, s: float) -> void:
	line(Vector2(x, y), Vector2(x + s * 0.05, y - s * 0.5), INK, s * 0.09)
	for k in 5:
		dot(Vector2(x + (k - 2) * s * 0.2, y - s * (0.62 + 0.16 * sin(k * 1.6))), s * 0.23, DEEP)
	for k in 3:
		dot(Vector2(x + (k - 0.5) * s * 0.2, y - s * 0.82), s * 0.11, Color("4b6a50"))


# ------------------------------------------------------------------ transforms

## Draw around p, turned by a and scaled by s, until home().
func at(p: Vector2, a := 0.0, s := 1.0) -> void:
	ci.draw_set_transform(p + off, a, Vector2(s, s))


## Back to the plain drawing space, shifted by off.
func home() -> void:
	ci.draw_set_transform(off, 0.0, Vector2.ONE)


## Rectangle with a printed outline.
func box(x: float, y: float, w: float, hh: float, c: Color, edge := 3.0) -> void:
	rect(x, y, w, hh, c)
	ci.draw_rect(Rect2(x, y, w, hh), INK, false, edge)


## Filled shape with a printed outline.
func cut(pts: PackedVector2Array, c: Color, edge := 2.0) -> void:
	var o := pts.duplicate()
	o.append(pts[0])
	o.append(pts[1])
	ci.draw_polyline(o, INK, edge * 2.0)
	poly(pts, c)


## A spoked wheel turned to angle a.
func wheel(p: Vector2, r: float, spokes: int, a: float, c: Color) -> void:
	dot(p, r, INK)
	dot(p, r - 1.6, Color("9aa3a0"))
	dot(p, r - 3.2, INK)
	for i in spokes:
		line(p, p + Vector2.from_angle(a + i * TAU / spokes) * (r - 2.5), c, 1.8)
	dot(p, r * 0.27, c)


## A trail of puffs from p, thinning out along drift.
func smoke(p: Vector2, drift: Vector2, size := 1.0, col := CREAM) -> void:
	for i in 9:
		var u := fposmod(i / 9.0 + t * 0.09, 1.0)
		dot(p + drift * u + Vector2(0, -sin(u * 9.0) * 8.0), (12.0 + u * 40.0) * size, col if i % 2 == 0 else col.darkened(0.06))
