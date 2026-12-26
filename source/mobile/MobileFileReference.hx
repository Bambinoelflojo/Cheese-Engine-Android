package mobile;

import openfl.events.Event;
import openfl.net.FileFilter;
import openfl.net.FileReference;
import haxe.io.Path;
import sys.io.File;

/**
 * FileReference para Android: los diálogos del sistema no existen aquí,
 * así que browse() y save() abren un explorador dentro del juego.
 */
@:access(openfl.net.FileReference)
class MobileFileReference extends FileReference
{
	override public function browse(typeFilter:Array<FileFilter> = null):Bool
	{
		__data = null;
		__path = null;

		var extensions:Array<String> = [];
		if (typeFilter != null)
			for (filter in typeFilter)
				for (part in filter.extension.split(';'))
					extensions.push(StringTools.replace(part, '*.', '').toLowerCase());

		FilePicker.open(FILE, extensions, null, picked, cancelled);
		return true;
	}

	public function browseDirectory():Bool
	{
		__data = null;
		__path = null;
		FilePicker.open(DIRECTORY, [], null, picked, cancelled);
		return true;
	}

	override public function save(data:Dynamic, defaultFileName:String = null):Void
	{
		__data = null;
		__path = null;
		if (data == null) return;

		FilePicker.open(SAVE, [], defaultFileName != null ? defaultFileName : 'archivo.json', function(path:String)
		{
			try
			{
				if (Std.isOfType(data, haxe.io.Bytes)) File.saveBytes(path, cast data);
				else File.saveContent(path, Std.string(data));
			}
			catch (e:Dynamic)
			{
				trace('No se pudo guardar $path: $e');
				dispatchEvent(new openfl.events.IOErrorEvent(openfl.events.IOErrorEvent.IO_ERROR));
				return;
			}
			name = Path.withoutDirectory(path);
			saveFileDialog_onSelect(path); // FileDialogHandler guarda la ruta aquí
			dispatchEvent(new Event(Event.COMPLETE));
		}, cancelled);
	}

	function picked(path:String):Void
	{
		__path = path;
		name = Path.withoutDirectory(path);
		// Unos editores escuchan SELECT y otros COMPLETE
		dispatchEvent(new Event(Event.SELECT));
		dispatchEvent(new Event(Event.COMPLETE));
	}

	function cancelled():Void
		dispatchEvent(new Event(Event.CANCEL));
}
