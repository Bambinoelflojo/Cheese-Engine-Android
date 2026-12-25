package mobile;

import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;
import flixel.input.keyboard.FlxKey;
import states.PlayState;

/**
 * Controles táctiles para Android.
 *
 * Cada botón envía la misma tecla que tengas configurada en Opciones > Controls,
 * así que menús, partida y scripts (Lua/HScript) funcionan sin cambios.
 * En la partida hay 4 carriles (la pantalla dividida en 4) y un botón de pausa;
 * fuera de ella, una cruceta y botones.
 */
@:access(states.PlayState)
class TouchControls extends Sprite
{
	public static var instance:TouchControls;
	public static var opacity:Float = 0.45;

	var buttons:Array<TouchKey> = [];
	var touches:Map<Int, TouchKey> = new Map();
	var releaseQueue:Array<Int> = [];
	var gameplay:Null<Bool> = null;

	public static function init():Void
	{
		if (instance != null) return;

		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		instance = new TouchControls();
		FlxG.stage.addChild(instance);

		FlxG.stage.addEventListener(TouchEvent.TOUCH_END, instance.onTouchEnd);
		FlxG.stage.addEventListener(Event.RESIZE, function(_) instance.gameplay = null);
		FlxG.signals.postUpdate.add(instance.update);

		#if android
		FlxG.android.preventDefaultKeys = [flixel.input.android.FlxAndroidKey.BACK];
		#end
	}

	static function isGameplay():Bool
	{
		var game:PlayState = PlayState.instance;
		return game != null && FlxG.state == game && FlxG.state.subState == null
			&& game.startedCountdown && !game.inCutscene && !game.endingSong;
	}

	function update():Void
	{
		// Las teclas se sueltan un fotograma después para no perder toques muy rápidos
		for (key in releaseQueue) send(KeyboardEvent.KEY_UP, key);
		releaseQueue.resize(0);

		// El botón "atrás" de Android funciona como ESC
		#if android
		if (FlxG.android.justPressed.BACK) send(KeyboardEvent.KEY_DOWN, keyFor(isGameplay() ? 'pause' : 'back'));
		if (FlxG.android.justReleased.BACK) releaseQueue.push(keyFor(isGameplay() ? 'pause' : 'back'));
		#end

		var now:Bool = isGameplay();
		if (now != gameplay) build(now);

		// Con controles de teclado el juego ignora las pulsaciones en "modo mando"
		if (Controls.instance != null && touches.iterator().hasNext()) Controls.instance.controllerMode = false;
	}

	function build(isPlay:Bool):Void
	{
		for (button in buttons)
		{
			release(button);
			removeChild(button);
		}
		buttons = [];
		touches = new Map();
		gameplay = isPlay;

		var w:Float = FlxG.stage.stageWidth;
		var h:Float = FlxG.stage.stageHeight;
		var s:Float = h / 7; // tamaño de un botón

		if (isPlay)
		{
			var lane:Float = w / 4;
			var actions = ['note_left', 'note_down', 'note_up', 'note_right'];
			var colors = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];
			for (i in 0...4)
				add(new TouchKey(keyFor.bind(actions[i]), '', colors[i], lane * i, s * 1.2, lane, h - s * 1.2, 0.04, 0.22));

			add(new TouchKey(keyFor.bind('pause'), 'II', 0xFFFFFF, w - s * 1.2, s * 0.1, s, s, opacity, 0.8));
		}
		else
		{
			var x:Float = s * 0.3;
			var y:Float = h - s * 3.2;
			pad('ui_up', '▲', x + s, y, s);
			pad('ui_left', '◀', x, y + s, s);
			pad('ui_right', '▶', x + s * 2, y + s, s);
			pad('ui_down', '▼', x + s, y + s * 2, s);

			pad('accept', 'A', w - s * 1.3, h - s * 1.3, s);
			pad('back', 'B', w - s * 2.4, h - s * 1.3, s);
			pad('reset', 'R', w - s * 1.3, h - s * 2.4, s);

			// Teclas fijas que usan algunos menús (Freeplay, selector de mods)
			fixed(FlxKey.SPACE, 'SPACE', w - s * 1.3, s * 0.1, s);
			fixed(FlxKey.CONTROL, 'CTRL', w - s * 2.4, s * 0.1, s);
			fixed(FlxKey.TAB, 'TAB', w - s * 3.5, s * 0.1, s);
		}
	}

	inline function pad(action:String, label:String, x:Float, y:Float, size:Float):Void
		add(new TouchKey(keyFor.bind(action), label, 0xFFFFFF, x, y, size, size, opacity * 0.6, opacity * 1.6));

	inline function fixed(key:FlxKey, label:String, x:Float, y:Float, size:Float):Void
		add(new TouchKey(function() return (key : Int), label, 0xFFFFFF, x, y, size, size * 0.7, opacity * 0.6, opacity * 1.6));

	function add(button:TouchKey):Void
	{
		buttons.push(button);
		addChild(button);
		button.addEventListener(TouchEvent.TOUCH_BEGIN, function(e:TouchEvent)
		{
			e.stopImmediatePropagation();
			touches.set(e.touchPointID, button);
			press(button);
		});
		// Evita que el toque sobre un botón haga además "clic" en el menú de detrás
		button.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent) e.stopImmediatePropagation());
	}

	function onTouchEnd(e:TouchEvent):Void
	{
		var button = touches.get(e.touchPointID);
		if (button == null) return;
		touches.remove(e.touchPointID);
		for (other in touches)
			if (other == button) return; // otro dedo sigue pulsando
		release(button);
	}

	function press(button:TouchKey):Void
	{
		if (button.heldKey != -1) return;
		var key = button.getKey();
		if (key <= 0) return;
		button.heldKey = key;
		button.alpha = button.downAlpha;
		releaseQueue.remove(key);
		if (Controls.instance != null) Controls.instance.controllerMode = false;
		send(KeyboardEvent.KEY_DOWN, key);
	}

	function release(button:TouchKey):Void
	{
		if (button.heldKey == -1) return;
		releaseQueue.push(button.heldKey);
		button.heldKey = -1;
		button.alpha = button.upAlpha;
	}

	static function keyFor(action:String):Int
	{
		var binds = ClientPrefs.keyBinds.get(action);
		if (binds != null)
		{
			// ENTER y ESC si están asignadas: SPACE y RETROCESO hacen otras cosas en algunos menús
			if (action == 'accept' && binds.contains(FlxKey.ENTER)) return FlxKey.ENTER;
			if ((action == 'back' || action == 'pause') && binds.contains(FlxKey.ESCAPE)) return FlxKey.ESCAPE;
			for (key in binds)
				if (key != NONE) return key;
		}
		return -1;
	}

	static function send(type:String, key:Int):Void
	{
		if (key > 0) FlxG.stage.dispatchEvent(new KeyboardEvent(type, true, false, 0, key));
	}
}

private class TouchKey extends Sprite
{
	public var getKey:Void->Int;
	public var heldKey:Int = -1;
	public var upAlpha:Float;
	public var downAlpha:Float;

	public function new(getKey:Void->Int, label:String, color:Int, x:Float, y:Float, w:Float, h:Float, upAlpha:Float, downAlpha:Float)
	{
		super();
		this.getKey = getKey;
		this.upAlpha = upAlpha;
		this.downAlpha = downAlpha;
		this.x = x;
		this.y = y;

		graphics.beginFill(color);
		graphics.drawRoundRect(3, 3, w - 6, h - 6, 24, 24);
		graphics.endFill();
		alpha = upAlpha;

		if (label != '')
		{
			var size = Std.int(h * (label.length > 2 ? 0.3 : 0.45));
			var text = new TextField();
			text.defaultTextFormat = new TextFormat('_sans', size, 0x000000, true, null, null, null, null, TextFormatAlign.CENTER);
			text.selectable = false;
			text.mouseEnabled = false;
			text.width = w;
			text.height = size * 1.4;
			text.y = (h - text.height) / 2;
			text.text = label;
			addChild(text);
		}
	}
}
