class_name Piece extends StyleBox
## Une pièce de bois, de fer, de cuir ou de parchemin, étirée sans déformer ses coins.
## Les images sont deux fois plus grandes que leur taille à l'écran : « ech » les ramène à la bonne.
var image: Texture2D
var marges := Vector4.ZERO       # gauche, haut, droite, bas : ce qui ne s'étire pas, en pixels de l'image
var ech := .5
var teinte := Color.WHITE
var deborde := 0.                # ombre et clous qui dépassent, en pixels de l'image
var fond: Texture2D              # posé derrière, à l'intérieur du cadre
var retrait := 0.

func _draw(ci: RID, r: Rect2) -> void:
	if fond: RenderingServer.canvas_item_add_texture_rect(ci, r.grow(-retrait), fond.get_rid())
	if not image: return
	var o := r.grow(deborde * ech); var t := image.get_size(); var k := ech
	k = minf(k, minf(o.size.x / maxf(1., marges.x + marges.z), o.size.y / maxf(1., marges.y + marges.w)))
	var x := [o.position.x, o.position.x + marges.x * k, o.end.x - marges.z * k, o.end.x]; var y := [o.position.y, o.position.y + marges.y * k, o.end.y - marges.w * k, o.end.y]
	var u := [0., marges.x, t.x - marges.z, t.x]; var v := [0., marges.y, t.y - marges.w, t.y]
	for i in 3:
		for j in 3:
			var d := Rect2(x[i], y[j], x[i + 1] - x[i], y[j + 1] - y[j])
			if d.size.x > .01 and d.size.y > .01: RenderingServer.canvas_item_add_texture_rect_region(ci, d, image.get_rid(), Rect2(u[i], v[j], u[i + 1] - u[i], v[j + 1] - v[j]), teinte)
