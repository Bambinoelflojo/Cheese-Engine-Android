package mobile;

import openfl.display.Sprite;
import openfl.display.JointStyle;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** Dibujo de los botones táctiles con estilo FNF. Todo se dibuja centrado en (0, 0). */
class ButtonArt
{
	static inline var INK:Int = 0x14101C;
	static inline var PURPLE:Int = 0x8B52E0;

	// Flecha de nota mirando a la izquierda, en un cuadro de -0.5 a 0.5
	static var ARROW:Array<Float> = [-0.46, 0, -0.04, -0.44, 0.10, -0.38, 0.10, -0.19, 0.42, -0.19, 0.46, -0.13,
		0.46, 0.13, 0.42, 0.19, 0.10, 0.19, 0.10, 0.38, -0.04, 0.44];

	public static function draw(art:Sprite, label:String, color:Int, w:Float, h:Float):Void
	{
		var size = Math.min(w, h) * 0.94;
		switch (label)
		{
			case '◀': arrow(art, 0xC24B99, size, 0);
			case '▼': arrow(art, 0x00C8F0, size, -90);
			case '▲': arrow(art, 0x12D80A, size, 90);
			case '▶': arrow(art, 0xF9393F, size, 180);
			case 'A': round(art, 0x2FCB43, size); text(art, 'A', size * 0.56, size);
			case 'B': round(art, 0xF9393F, size); text(art, 'B', size * 0.56, size);
			case 'R': round(art, 0x1EB4E8, size); text(art, 'R', size * 0.56, size);
			case 'II': round(art, 0xFFAA1E, size); pauseBars(art, size);
			default:
				var fill = color != 0xFFFFFF ? color : PURPLE;
				if (label == '◀ VOLVER')
				{
					fill = 0xF9393F;
					label = 'VOLVER';
				}
				pill(art, fill, w - 8, h - 8);
				var font = Math.min(h * 0.36, (w - 16) / Math.max(3, label.length) * 1.5);
				text(art, label, font, w);
		}
	}

	static function arrow(art:Sprite, color:Int, size:Float, angle:Float):Void
	{
		var g = art.graphics;
		var shape = function(scale:Float, dy:Float)
		{
			var i = 0;
			while (i < ARROW.length)
			{
				var x = ARROW[i] * size * scale;
				var y = ARROW[i + 1] * size * scale + dy;
				if (i == 0) g.moveTo(x, y);
				else g.lineTo(x, y);
				i += 2;
			}
			g.lineTo(ARROW[0] * size * scale, ARROW[1] * size * scale + dy);
		};
		// Con giro positivo (horario), la flecha izquierda pasa a apuntar arriba
		art.rotation = angle;

		g.lineStyle(size * 0.13, INK, 1, false, null, null, JointStyle.ROUND);
		g.beginFill(color);
		shape(0.9, 0);
		g.endFill();
		g.lineStyle(size * 0.045, 0xFFFFFF, 0.85, false, null, null, JointStyle.ROUND);
		shape(0.62, 0);
		g.lineStyle();
	}

	static function round(art:Sprite, color:Int, size:Float):Void
	{
		var g = art.graphics;
		var r = size / 2;
		g.beginFill(INK);
		g.drawCircle(0, r * 0.07, r);
		g.endFill();
		g.beginFill(color);
		g.drawCircle(0, -r * 0.02, r * 0.84);
		g.endFill();
		g.beginFill(0xFFFFFF, 0.28);
		g.drawEllipse(-r * 0.56, -r * 0.74, r * 1.12, r * 0.5);
		g.endFill();
	}

	static function pauseBars(art:Sprite, size:Float):Void
	{
		var g = art.graphics;
		g.lineStyle(size * 0.05, INK);
		g.beginFill(0xFFFFFF);
		g.drawRoundRect(-size * 0.19, -size * 0.22, size * 0.14, size * 0.44, size * 0.06);
		g.drawRoundRect(size * 0.05, -size * 0.22, size * 0.14, size * 0.44, size * 0.06);
		g.endFill();
		g.lineStyle();
	}

	static function pill(art:Sprite, color:Int, w:Float, h:Float):Void
	{
		var g = art.graphics;
		var corner = h * 0.55;
		g.beginFill(INK);
		g.drawRoundRect(-w / 2, -h / 2, w, h, corner);
		g.endFill();
		g.beginFill(color);
		g.drawRoundRect(-w / 2 + 5, -h / 2 + 4, w - 10, h - 13, corner * 0.8);
		g.endFill();
		g.beginFill(0xFFFFFF, 0.25);
		g.drawRoundRect(-w / 2 + 11, -h / 2 + 7, w - 22, h * 0.24, h * 0.24);
		g.endFill();
	}

	/** Texto blanco con contorno grueso, como las letras de los menús. */
	static function text(art:Sprite, value:String, size:Float, width:Float):Void
	{
		var font = openfl.utils.Assets.getFont('assets/fonts/vcr.ttf');
		var name = font != null ? font.fontName : '_sans';
		var outline = Math.max(2, size * 0.09);

		var add = function(color:Int, dx:Float, dy:Float)
		{
			var field = new TextField();
			field.embedFonts = font != null;
			field.defaultTextFormat = new TextFormat(name, Std.int(size), color, false, null, null, null, null, TextFormatAlign.CENTER);
			field.selectable = false;
			field.width = width;
			field.height = size * 1.4;
			field.x = -width / 2 + dx;
			field.y = -size * 0.62 + dy;
			field.text = value;
			art.addChild(field);
		};

		for (i in 0...8)
			add(INK, Math.cos(i * Math.PI / 4) * outline, Math.sin(i * Math.PI / 4) * outline);
		add(0xFFFFFF, 0, 0);
	}
}
