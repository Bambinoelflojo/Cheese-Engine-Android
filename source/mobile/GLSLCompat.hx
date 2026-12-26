package mobile;

import lime.graphics.opengl.GL;
import lime.graphics.opengl.GLProgram;
import lime.graphics.opengl.GLShader;
import lime.graphics.WebGLRenderContext;
import mobile.GLSLTranslator;

/** Compila un shader probando de la versión más parecida a PC a la más antigua. */
class GLSLCompat
{
	/** Devuelve null si ninguna versión compila. */
	public static function build(gl:WebGLRenderContext, vertex:String, fragment:String, positionName:String):GLProgram
	{
		var targets:Array<GLSLTarget> = [ES100];
		var version:String = gl.getParameter(gl.SHADING_LANGUAGE_VERSION);
		var number = ~/([0-9]+)\.([0-9]+)/;
		if (version != null && number.match(version))
		{
			var glsl = Std.parseInt(number.matched(1)) * 100 + Std.parseInt(number.matched(2));
			if (glsl >= 300) targets = [ES300, ES100, ES300_FLOATS];
			var extensions = gl.getSupportedExtensions();
			if (glsl >= 310 && extensions != null
				&& (extensions.contains('GL_EXT_shader_implicit_conversions') || extensions.contains('EXT_shader_implicit_conversions')))
				targets.unshift(ES310);
		}

		var log = '';
		for (target in targets)
		{
			var vs = compile(gl, GLSLTranslator.translate(vertex, false, target), gl.VERTEX_SHADER);
			var fs = compile(gl, GLSLTranslator.translate(fragment, true, target), gl.FRAGMENT_SHADER);
			var program = gl.createProgram();
			gl.attachShader(program, vs);
			gl.attachShader(program, fs);
			// Algunos controladores no dibujan si el atributo 0 no es la posición
			if (positionName != null) gl.bindAttribLocation(program, 0, positionName);
			gl.linkProgram(program);

			if (gl.getProgramParameter(program, gl.LINK_STATUS) != 0)
			{
				applyDefaults(gl, program, vertex + '\n' + fragment);
				return program;
			}

			log += '$target:\n${gl.getShaderInfoLog(vs)}\n${gl.getShaderInfoLog(fs)}\n${gl.getProgramInfoLog(program)}\n';
			gl.deleteProgram(program);
			gl.deleteShader(vs);
			gl.deleteShader(fs);
		}
		trace('Shader incompatible con este dispositivo:\n$log');
		return null;
	}

	static function compile(gl:WebGLRenderContext, source:String, type:Int):GLShader
	{
		var shader = gl.createShader(type);
		gl.shaderSource(shader, source);
		gl.compileShader(shader);
		return shader;
	}

	static function applyDefaults(gl:WebGLRenderContext, program:GLProgram, source:String):Void
	{
		var defaults = GLSLTranslator.uniformDefaults(source);
		if (defaults.length == 0) return;

		gl.useProgram(program);
		for (uniform in defaults)
		{
			var location = gl.getUniformLocation(program, uniform.name);
			var v = uniform.values;
			if (uniform.isInt) gl.uniform1i(location, Std.int(v[0]));
			else switch (v.length)
			{
				case 1: gl.uniform1f(location, v[0]);
				case 2: gl.uniform2f(location, v[0], v[1]);
				case 3: gl.uniform3f(location, v[0], v[1], v[2]);
				default: gl.uniform4f(location, v[0], v[1], v[2], v[3]);
			}
		}
		gl.useProgram(null);
	}
}
