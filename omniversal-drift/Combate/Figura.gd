extends Node2D

# El mismo sprite por píxeles para la patrulla y el duelo.
const COLORES = {
	"x": "191524", "a": "423449", "b": "735167", "c": "b27460",
	"r": "942637", "s": "ed5941", "p": "e5a877", "o": "ffc665",
	"m": "754334", "t": "a75d38", "e": "fff6cf"
}
const CAPUCHA = [
	"      xxxxxx      ",
	"    xxbbbbbbxx    ",
	"   xbbbaaaaaabx   ",
	"  xbbbaaaaaaaabx  ",
	"  xbbaaxxxxxxxax  ",
	" xbbaxxpppppppxax ",
	" xbaxpppxppppxpxx ",
	" xbaxpppexpppepxx ",
	" xaaaxrrrrsssssx  ",
	" xaaaxssrrrrrrrx  ",
	"  xaxrrrssrrrrx   ",
	"  xxmxxrrrrrxxmx  ",
	" xxcttmxxxxxmttcx ",
	" xmtmmmtmxmtmmmtx ",
	" xamxaaatttaaaxmx ",
	" xabxaattmtaaaxax ",
	" xxxxttmxaamtmxxx ",
	" xppxmmmmoommmxppx",
	" xxxxttttootttxxxx",
	"    xaammmmmax    ",
	"   xaabaxxaabax   ",
	"   xaaax  xaaax   ",
]
var paso := 0.0

func avanzar(delta: float, movimiento: float) -> void:
	if absf(movimiento) > 1:
		scale.x = signf(movimiento)
		paso += delta * 12
	else:
		paso = 0
	queue_redraw()

func _draw() -> void:
	var rebote := roundf(absf(sin(paso)))
	for lado in [-1, 1]:
		var pie := Vector2(lado * 12 - 8, 25 - maxf(0, sin(paso) * lado) * 6)
		draw_rect(Rect2(pie, Vector2(18, 12)), Color("191524"))
		draw_rect(Rect2(pie + Vector2(3, 2), Vector2(12, 5)), Color("754334"))
	for y in CAPUCHA.size():
		for x in CAPUCHA[y].length():
			var c: String = CAPUCHA[y][x]
			if c != " ":
				draw_rect(Rect2((x-9)*3, (y-12-rebote)*3, 3, 3), Color(COLORES[c]))
