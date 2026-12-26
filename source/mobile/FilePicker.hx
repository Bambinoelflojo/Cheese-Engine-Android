package mobile;

import haxe.io.Path;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import sys.FileSystem;

enum PickerMode
{
	FILE;
	DIRECTORY;
	SAVE;
}

/** Explorador de archivos simple, limitado a la carpeta del juego. */
class FilePicker extends Sprite
{
	public static var current:FilePicker;
	static var lastFolder:String;

	static inline var ROWS:Int = 8;

	var mode:PickerMode;
	var extensions:Array<String>;
	var onPick:String->Void;
	var onCancel:Void->Void;
	var root_:String;
	var folder:String;
	var page:Int = 0;
	var nameField:TextField;
	var content:Sprite = new Sprite();
	var unit:Float;

	public static function open(mode:PickerMode, extensions:Array<String>, defaultName:String, onPick:String->Void, onCancel:Void->Void):Void
	{
		if (current != null) current.close();
		current = new FilePicker(mode, extensions, defaultName, onPick, onCancel);
		FlxG.stage.addChild(current);
		FlxG.keys.enabled = false;
		FlxG.mouse.enabled = false;
	}

	function new(mode:PickerMode, extensions:Array<String>, defaultName:String, onPick:String->Void, onCancel:Void->Void)
	{
		super();
		this.mode = mode;
		this.extensions = extensions;
		this.onPick = onPick;
		this.onCancel = onCancel;

		root_ = Path.removeTrailingSlashes(Sys.getCwd());
		folder = lastFolder;
		if (folder == null || !FileSystem.exists(folder))
		{
			folder = root_ + '/mods';
			var mod = Mods.currentModDirectory;
			if (mod != null && mod.length > 0 && FileSystem.exists('$folder/$mod')) folder += '/$mod';
			if (!FileSystem.exists(folder)) folder = root_;
		}

		var w = FlxG.stage.stageWidth;
		var h = FlxG.stage.stageHeight;
		unit = h / (ROWS + 4);
		graphics.beginFill(0x101018, 0.97);
		graphics.drawRect(0, 0, w, h);
		graphics.endFill();
		addChild(content);

		if (mode == SAVE)
		{
			nameField = label(defaultName, 0xFF000000);
			nameField.type = TextFieldType.INPUT;
			nameField.selectable = true;
			nameField.mouseEnabled = true;
			nameField.background = true;
			nameField.backgroundColor = 0xFFFFFF;
			nameField.x = unit * 0.5;
			nameField.y = h - unit * 2.4;
			nameField.width = w - unit;
			addChild(nameField);
		}

		// Los toques no deben llegar al editor que está debajo
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_UP, MouseEvent.CLICK, MouseEvent.MOUSE_WHEEL])
			addEventListener(type, function(e:MouseEvent) e.stopImmediatePropagation());

		refresh();
	}

	function refresh():Void
	{
		content.removeChildren();
		var w:Float = FlxG.stage.stageWidth;
		var h:Float = FlxG.stage.stageHeight;

		var title = label(folder.substr(root_.length) == '' ? '/' : folder.substr(root_.length), 0xFFFFD060);
		title.x = unit * 0.5;
		title.y = unit * 0.2;
		title.width = w - unit;
		content.addChild(title);

		var folders:Array<String> = [];
		var files:Array<String> = [];
		try
		{
			for (entry in FileSystem.readDirectory(folder))
			{
				if (FileSystem.isDirectory('$folder/$entry')) folders.push(entry);
				else if (mode != DIRECTORY && (extensions.length == 0 || extensions.contains(Path.extension(entry).toLowerCase())))
					files.push(entry);
			}
		}
		catch (e:Dynamic) trace('No se pudo leer $folder: $e');

		folders.sort(Reflect.compare);
		files.sort(Reflect.compare);

		var entries:Array<{text:String, action:Void->Void}> = [];
		if (folder != root_) entries.push({text: '[..]  subir', action: function() go(Path.directory(folder))});
		for (name in folders) entries.push({text: '[$name]', action: function() go('$folder/$name')});
		for (name in files)
			entries.push({text: name, action: function()
			{
				if (mode == SAVE) nameField.text = name;
				else finish('$folder/$name');
			}});

		var pages = Std.int(Math.max(1, Math.ceil(entries.length / ROWS)));
		page = (page + pages) % pages;
		for (i in 0...ROWS)
		{
			var entry = entries[page * ROWS + i];
			if (entry != null) button(entry.text, unit * 0.5, unit * (1.2 + i), w - unit * 3, entry.action);
		}

		if (pages > 1)
		{
			button('▲', w - unit * 2.2, unit * 1.2, unit * 1.7, function() { page--; refresh(); });
			button('▼', w - unit * 2.2, unit * 3.2, unit * 1.7, function() { page++; refresh(); });
		}

		var third = (w - unit) / 3;
		var bottom = h - unit * 1.2;
		button('CANCELAR', unit * 0.5, bottom, third - 8, function()
		{
			var callback = onCancel;
			close();
			callback();
		});
		if (mode == SAVE)
			button('GUARDAR AQUÍ', unit * 0.5 + third * 2, bottom, third, function()
			{
				var name = StringTools.trim(nameField.text);
				if (name.length > 0 && name.indexOf('/') < 0) finish('$folder/$name');
			});
		else if (mode == DIRECTORY)
			button('ELEGIR CARPETA', unit * 0.5 + third * 2, bottom, third, function() finish(folder));
	}

	function go(target:String):Void
	{
		folder = target;
		page = 0;
		refresh();
	}

	function finish(path:String):Void
	{
		lastFolder = folder;
		var callback = onPick;
		close();
		callback(path);
	}

	function close():Void
	{
		if (parent != null) parent.removeChild(this);
		if (current == this) current = null;
		FlxG.keys.enabled = true;
		FlxG.mouse.enabled = true;
	}

	function label(text:String, color:Int):TextField
	{
		var field = new TextField();
		field.defaultTextFormat = new TextFormat('_sans', Std.int(unit * 0.45), color);
		field.selectable = false;
		field.mouseEnabled = false;
		field.height = unit * 0.8;
		field.text = text;
		return field;
	}

	function button(text:String, x:Float, y:Float, width:Float, action:Void->Void):Void
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0x34344A);
		sprite.graphics.drawRoundRect(0, 0, width, unit * 0.9, 16, 16);
		sprite.graphics.endFill();
		sprite.x = x;
		sprite.y = y;
		var field = label(text, 0xFFFFFFFF);
		field.x = 12;
		field.y = unit * 0.1;
		field.width = width - 24;
		sprite.addChild(field);
		sprite.addEventListener(MouseEvent.CLICK, function(_) action());
		content.addChild(sprite);
	}
}
