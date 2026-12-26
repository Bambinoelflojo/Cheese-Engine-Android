package mobile;

using StringTools;

enum GLSLTarget
{
	ES310; // OpenGL ES 3.1 con conversiones implícitas, como en PC
	ES300;
	ES300_FLOATS; // ES 3.0 convirtiendo "1" en "1.0"
	ES100;
}

/** Adapta shaders escritos para PC (GLSL de escritorio) a GLSL ES. Solo texto, sin OpenGL. */
class GLSLTranslator
{
	static var PRECISION = "#ifdef GL_FRAGMENT_PRECISION_HIGH\nprecision highp float;\n#else\nprecision mediump float;\n#endif\nprecision highp int;\n";

	public static function translate(source:String, fragment:Bool, target:GLSLTarget):String
	{
		var code = clean(source);
		var head = '';

		if (target == ES100)
		{
			head = '#extension GL_OES_standard_derivatives : enable\n' + PRECISION;
			// Shaders escritos para GLSL 130+
			if (code.indexOf('texture2D') < 0 && ~/\btexture\s*\(/.match(code)) head += '#define texture texture2D\n';
			return head + code;
		}

		if (target == ES310) head = '#version 310 es\n#extension GL_EXT_shader_implicit_conversions : enable\n';
		else head = '#version 300 es\n';
		head += PRECISION + '#define texture2D texture\n#define textureCube texture\n#define texture2DProj textureProj\n#define texture2DLod textureLod\n';

		if (fragment)
		{
			head += '#define varying in\n';
			var usesBuiltin = ~/\bgl_Frag(Color|Data)\b/.match(code);
			if (usesBuiltin)
			{
				head += 'out vec4 pe_FragColor;\n';
				code = ~/\bgl_FragData\s*\[\s*0\s*\]/g.replace(code, 'pe_FragColor');
				code = ~/\bgl_FragColor\b/g.replace(code, 'pe_FragColor');
			}
		}
		else head += '#define attribute in\n#define varying out\n';

		if (target == ES300_FLOATS) code = floatLiterals(code);
		return head + code;
	}

	/** Quita #version y los valores iniciales de los uniform, que GLSL ES no admite. */
	static function clean(source:String):String
	{
		var code = source.replace('\r', '');
		code = ~/^[ \t]*#version[^\n]*$/gm.replace(code, '');
		return ~/\b(uniform\s+(?:(?:lowp|mediump|highp)\s+)?\w+\s+\w+)\s*=[^;]*;/g.replace(code, '$1;');
	}

	/** Valores iniciales que tenían los uniform, para aplicarlos después de enlazar. */
	public static function uniformDefaults(source:String):Array<{name:String, values:Array<Float>, isInt:Bool}>
	{
		var found = [];
		var regex = ~/\buniform\s+(?:(?:lowp|mediump|highp)\s+)?(float|int|bool|vec2|vec3|vec4)\s+(\w+)\s*=\s*([^;]*);/;
		var rest = source;
		while (regex.match(rest))
		{
			var type = regex.matched(1);
			var name = regex.matched(2);
			var value = regex.matched(3).trim();
			rest = regex.matchedRight();

			var open = value.indexOf('(');
			if (open >= 0) value = value.substring(open + 1, value.lastIndexOf(')'));

			var values:Array<Float> = [];
			for (part in value.split(','))
			{
				var text = part.trim();
				var number = text == 'true' ? 1.0 : (text == 'false' ? 0.0 : Std.parseFloat(text));
				if (Math.isNaN(number))
				{
					values = null; // una expresión: se deja en 0
					break;
				}
				values.push(number);
			}
			if (values == null) continue;

			var size = type.startsWith('vec') ? Std.parseInt(type.substr(3)) : 1;
			while (values.length < size) values.push(values[0]);
			found.push({name: name, values: values, isInt: type == 'int' || type == 'bool'});
		}
		return found;
	}

	static function floatLiterals(code:String):String
	{
		var lines = code.split('\n');
		var skip = ~/\b(int|uint|ivec[234]|for|switch|case)\b|^\s*#|\blayout\b/;
		for (i in 0...lines.length)
		{
			var line = lines[i];
			if (skip.match(line)) continue;

			var out = new StringBuf();
			var depth = 0; // dentro de [ ] los índices siguen siendo enteros
			var p = 0;
			while (p < line.length)
			{
				var c = line.charCodeAt(p);
				if (isWord(c))
				{
					var start = p;
					while (p < line.length && (isWord(line.charCodeAt(p)) || line.charCodeAt(p) == '.'.code)) p++;
					var word = line.substring(start, p);
					out.add(word);
					var previous = start > 0 ? line.charCodeAt(start - 1) : 0;
					if (depth == 0 && previous != '.'.code && ~/^[0-9]+$/.match(word)) out.add('.0');
					continue;
				}
				if (c == '['.code) depth++;
				if (c == ']'.code) depth--;
				out.addChar(c);
				p++;
			}
			lines[i] = out.toString();
		}
		return lines.join('\n');
	}

	static inline function isWord(c:Int):Bool
		return (c >= '0'.code && c <= '9'.code) || (c >= 'a'.code && c <= 'z'.code) || (c >= 'A'.code && c <= 'Z'.code) || c == '_'.code;
}
