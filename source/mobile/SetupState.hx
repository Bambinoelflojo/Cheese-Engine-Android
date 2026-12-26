package mobile;

import flixel.FlxState;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;


/** Primera ejecución: pide el permiso y copia los datos del juego desde el APK. */
@:access(lime.utils.AssetLibrary)
class SetupState extends FlxState
{
	var text:FlxText;
	var pending:Array<String> = null;
	var total:Int = 0;
	var failed:Int = 0;
	var finished:Bool = false;
	var errors:Array<String> = [];

	override function create():Void
	{
		super.create();
		text = new FlxText(40, 0, FlxG.width - 80, '', 28);
		text.alignment = CENTER;
		add(text);
		show('Cheese Engine necesita permiso para usar la carpeta\n${Storage.ROOT}\n\nToca la pantalla, activa el permiso y vuelve al juego.');
	}

	function show(message:String):Void
	{
		text.text = message;
		text.screenCenter(Y);
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (finished) return;

		if (pending == null)
		{
			if (Storage.enter()) start();
			else if (FlxG.mouse.justPressed) Storage.requestPermission();
			return;
		}

		// Se copia por tandas para que la pantalla siga respondiendo
		var limit = haxe.Timer.stamp() + 0.05;
		while (pending.length > 0 && haxe.Timer.stamp() < limit) copy(pending.pop());

		if (pending.length > 0)
			show('Copiando los datos del juego...\n${total - pending.length} / $total\n\nSolo pasa la primera vez. No cierres el juego.');
		else if (failed > 0)
		{
			// Se guarda el motivo y se puede seguir jugando
			try File.saveContent('errores_copia.txt', errors.join('\n')) catch (e:Dynamic) {}
			show('No se pudieron copiar $failed archivos.\nLa lista está en errores_copia.txt\n\nToca para continuar.');
			if (FlxG.mouse.justPressed) done();
		}
		else done();
	}

	function done():Void
	{
		finished = true;
		Storage.markReady();
		FlxG.switchState(new states.InitialState());
	}

	function start():Void
	{
		if (Storage.isReady())
		{
			done();
			return;
		}
		failed = 0;
		errors = [];
		pending = lime.utils.Assets.list();
		total = pending.length;
	}

	function copy(id:String):Void
	{
		// Los recursos incrustados (assets/embed, Flixel) ya van dentro del programa
		var library = lime.utils.Assets.getLibrary('default');
		if (library != null && library.classTypes.exists(id)) return;

		var path = id.substr(id.indexOf(':') + 1);
		// Lo que el usuario ha modificado en mods no se pisa
		if ((StringTools.startsWith(path, 'mods/') || path == 'modsList.txt') && FileSystem.exists(path)) return;
		try
		{
			var bytes = lime.utils.Assets.getBytes(id);
			if (bytes == null) return; // recursos incrustados en el programa
			var folder = Path.directory(path);
			if (folder.length > 0 && !FileSystem.exists(folder)) FileSystem.createDirectory(folder);
			File.saveBytes(path, bytes);
		}
		catch (e:Dynamic)
		{
			trace('No se pudo copiar $id: $e');
			errors.push('$id -> $e');
			failed++;
		}
	}
}
