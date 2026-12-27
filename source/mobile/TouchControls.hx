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
import backend.ui.PsychUIInputText;

/**
 * Controles táctiles para Android.
 *
 * Cada botón envía la misma tecla que tengas configurada en Opciones > Controls,
 * así que menús, partida y scripts (Lua/HScript) funcionan sin cambios.
 * En los editores hay una barra con sus atajos, rueda y clic derecho.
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
	var taps:Array<Int> = []; // teclas pendientes de gestos, una por fotograma

	// Gestos en los menús
	var finger:Int = -1;
	var startX:Float = 0;
	var startY:Float = 0;
	var moved:Bool = false;
	var tapped:Bool = false;
	var tapX:Float = 0;
	var tapY:Float = 0;
	var padOpen:Bool = false;
	var context:String = null;

	// Editores
	var panelOpen:Bool = false;
	var rightClick:Bool = false;
	var rightDown:Bool = false;
	var held:Map<Int, Bool> = new Map(); // SHIFT, CTRL y ALT fijados
	var typing:PsychUIInputText = null;
	var preview:TextField;

	public static function init():Void
	{
		if (instance != null) return;

		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		instance = new TouchControls();
		FlxG.stage.addChild(instance);

		FlxG.stage.addEventListener(TouchEvent.TOUCH_END, instance.onTouchEnd);
		FlxG.stage.addEventListener(Event.RESIZE, function(_) instance.context = null);

		// Vuelve a sacar el teclado si se había cerrado y se toca el campo de texto
		FlxG.stage.addEventListener(MouseEvent.MOUSE_UP, function(_)
		{
			if (instance.typing != null) FlxG.stage.window.textInputEnabled = true;
		});

		// Clic derecho: el siguiente toque se convierte en botón derecho
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_UP])
		{
			FlxG.stage.addEventListener(type, instance.onMouse, true, 100);
			FlxG.stage.addEventListener(type, instance.onMouse, false, 100);
		}
		FlxG.stage.addEventListener(TouchEvent.TOUCH_BEGIN, instance.onSwipeStart);
		FlxG.stage.addEventListener(TouchEvent.TOUCH_MOVE, instance.onSwipeMove);
		FlxG.signals.postUpdate.add(instance.update);

		#if android
		FlxG.android.preventDefaultKeys = [flixel.input.android.FlxAndroidKey.BACK];
		#end
	}

	/** "play", "menu" o el nombre del editor abierto. */
	static function getContext():String
	{
		if (FlxG.state == null) return 'menu';
		if (Std.isOfType(FlxG.state, SetupState)) return 'none';
		if (Std.isOfType(FlxG.state.subState, states.editors.content.EditorPlayState)) return 'play';

		var game:PlayState = PlayState.instance;
		if (game != null && FlxG.state == game && FlxG.state.subState == null
			&& game.startedCountdown && !game.inCutscene && !game.endingSong)
			return 'play';

		var name = Type.getClassName(Type.getClass(FlxG.state));
		if (name != null && StringTools.startsWith(name, 'states.editors.') && !StringTools.endsWith(name, 'MasterEditorMenu'))
			return name.substr(name.lastIndexOf('.') + 1);
		return 'menu';
	}

	function update():Void
	{
		// Las teclas se sueltan un fotograma después para no perder toques muy rápidos
		for (key in releaseQueue) send(KeyboardEvent.KEY_UP, key);
		releaseQueue.resize(0);

		if (tapped)
		{
			tapped = false;
			if (context == 'menu') MenuTouch.tap(this, tapX, tapY);
		}
		else if (releaseQueue.length == 0 && taps.length > 0)
		{
			var key = taps.shift();
			send(KeyboardEvent.KEY_DOWN, key);
			releaseQueue.push(key);
		}

		// El selector de archivos ocupa toda la pantalla
		visible = FilePicker.current == null;

		var now = getContext();

		// El botón "atrás" de Android funciona como ESC
		#if android
		var backKey = keyFor(now == 'play' ? 'pause' : 'back');
		if (FlxG.android.justPressed.BACK) send(KeyboardEvent.KEY_DOWN, backKey);
		if (FlxG.android.justReleased.BACK) releaseQueue.push(backKey);
		#end

		if (now != context)
		{
			panelOpen = false;
			rightClick = false;
			clearModifiers();
			build(now);
		}

		updateKeyboard();

		// Botones que se repiten mientras se mantienen (rueda del ratón)
		for (button in buttons)
			if (button.onHold != null && button.heldKey != -1)
			{
				button.holdTime -= FlxG.elapsed;
				if (button.holdTime <= 0)
				{
					button.holdTime = 0.1;
					button.onHold();
				}
			}

		// Con controles de teclado el juego ignora las pulsaciones en "modo mando"
		if (Controls.instance != null && touches.iterator().hasNext()) Controls.instance.controllerMode = false;
	}

	function updateKeyboard():Void
	{
		var focus = PsychUIInputText.focusOn;
		if (focus != null && !focus.exists) focus = null;

		if (focus != typing)
		{
			typing = focus;
			FlxG.stage.window.textInputEnabled = focus != null;
			build(context);
		}
		if (preview != null && typing != null) preview.text = typing.text;
	}

	function build(now:String):Void
	{
		for (button in buttons)
		{
			release(button);
			removeChild(button);
		}
		buttons = [];
		touches = new Map();
		if (context != now) { padOpen = false; finger = -1; taps = []; }
		context = now;
		if (preview != null)
		{
			removeChild(preview);
			preview = null;
		}

		var w:Float = FlxG.stage.stageWidth;
		var h:Float = FlxG.stage.stageHeight;
		var s:Float = h / 7; // tamaño de un botón
		opacity = ClientPrefs.data.padAlpha;

		if (typing != null)
		{
			// El teclado tapa media pantalla: se muestra arriba lo que se escribe
			preview = new TextField();
			preview.defaultTextFormat = new TextFormat('_sans', Std.int(h / 24), 0x000000);
			preview.background = true;
			preview.backgroundColor = 0xFFFFFF;
			preview.selectable = false;
			preview.mouseEnabled = false;
			preview.x = w * 0.15;
			preview.width = w * 0.7;
			preview.height = h / 15;
			preview.text = typing.text;
			addChild(preview);
		}
		else if (now == 'play') buildPlay(w, h, s);
		else if (now == 'none') {}
		else if (now == 'menu')
		{
			pad('back', '◀ VOLVER', s * 0.1, s * 0.1, s);
			tool(padOpen ? 'OCULTAR' : 'BOTONES', w - s * 1.3, s * 0.1, s * 1.2, s * 0.6, function()
			{
				padOpen = !padOpen;
				build(context);
			});
			if (!padOpen) return;

			var x:Float = s * 0.3;
			var y:Float = h - s * 3.2;
			pad('ui_up', '▲', x + s, y, s);
			pad('ui_left', '◀', x, y + s, s);
			pad('ui_right', '▶', x + s * 2, y + s, s);
			pad('ui_down', '▼', x + s, y + s * 2, s);

			pad('accept', 'A', w - s * 1.3, h - s * 1.3, s);
			pad('back', 'B', w - s * 2.4, h - s * 1.3, s);
			pad('reset', 'R', w - s * 1.3, h - s * 2.4, s);

			// Teclas fijas que usan algunos menús (Freeplay, selector de mods, editores)
			fixed(FlxKey.SPACE, 'SPACE', w - s * 2.4, s * 0.1, s);
			fixed(FlxKey.CONTROL, 'CTRL', w - s * 3.5, s * 0.1, s);
			fixed(FlxKey.TAB, 'TAB', w - s * 4.6, s * 0.1, s);
			fixed(FlxKey.SEVEN, 'EDIT', w - s * 5.7, s * 0.1, s);
		}
		else buildEditor(now, w, h);
	}

	/** Controles de partida: hitbox o flechas V-Slice, más los botones extra. */
	function buildPlay(w:Float, h:Float, s:Float):Void
	{
		var prefs = ClientPrefs.data;
		var actions = ['note_left', 'note_down', 'note_up', 'note_right'];
		var colors = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];
		var invisible = prefs.hitboxStyle == 'Invisible';
		var idle:Float = invisible ? 0.001 : prefs.hitboxAlpha * 0.15;
		var pressed:Float = invisible ? 0.001 : prefs.hitboxAlpha;

		var extras:Int = prefs.extraHitbox == 'None' ? 0 : Std.parseInt(prefs.extraHitbox);
		var extraTop = prefs.extraPosition == 'Top';
		var strip:Float = h * 0.2;
		var top:Float = s * 1.2;
		var bottom:Float = h;
		var vslice = MobileLayout.isVSlice() && PlayState.instance != null && PlayState.instance.playerStrums.length >= 4;

		if (extras > 0 && !vslice)
		{
			if (extraTop) top += strip;
			else bottom -= strip;
		}

		// Con flechas V-Slice cada carril rodea a su flecha y son invisibles
		var edges:Array<Float> = [0, w / 4, w / 2, w * 3 / 4, w];
		if (vslice)
		{
			var strums = PlayState.instance.playerStrums.members;
			var scale = FlxG.scaleMode.scale.x;
			for (i in 1...4)
				edges[i] = FlxG.game.x + (strums[i - 1].x + strums[i - 1].width / 2 + strums[i].x + strums[i].width / 2) / 2 * scale;
			top = h * 0.5;
		}

		for (i in 0...4)
		{
			var lane = new TouchKey(keyFor.bind(actions[i]), '', colors[i], edges[i], top, edges[i + 1] - edges[i], bottom - top,
				vslice ? 0.001 : idle, vslice ? 0.001 : pressed, prefs.hitboxStyle == 'Gradient');
			lane.vibrate = prefs.mobileVibration;
			add(lane);
		}

		var keys = [FlxKey.SPACE, FlxKey.SHIFT];
		var names = ['SPACE', 'SHIFT'];
		var extraColors = [0xFFD060, 0x60C0FF];
		for (i in 0...extras)
		{
			var key:Int = keys[i];
			var button = if (vslice)
				new TouchKey(function() return key, names[i], extraColors[i], i == 0 ? s * 0.1 : w - s * 1.4, extraTop ? s * 1.4 : h - s * 1.4,
					s * 1.3, s * 1.3, Math.max(idle * 3, 0.001), pressed);
			else
				new TouchKey(function() return key, '', extraColors[i], w / extras * i, extraTop ? s * 1.2 : h - strip, w / extras, strip,
					idle, pressed, prefs.hitboxStyle == 'Gradient');
			button.vibrate = prefs.mobileVibration;
			add(button);
		}

		add(new TouchKey(keyFor.bind('pause'), 'II', 0xFFFFFF, w - s * 1.2, s * 0.1, s, s, Math.min(1, opacity * 1.7), 1));
	}

	/** Barra inferior de los editores. Plegada solo ocupa una fila. */
	function buildEditor(name:String, w:Float, h:Float):Void
	{
		var cell:Float = w / 16;
		var tall:Float = h / 14;
		var y:Float = h - tall;

		tool(panelOpen ? 'OCULTAR' : 'TECLAS', 0, y, cell * 2, tall, function()
		{
			panelOpen = !panelOpen;
			if (!panelOpen) clearModifiers();
			build(context);
		});
		fixed(FlxKey.ESCAPE, 'ESC', cell * 2, y, cell, tall);
		wheel('RUEDA ▲', 1, cell * 3, y, cell * 1.5, tall);
		wheel('RUEDA ▼', -1, cell * 4.5, y, cell * 1.5, tall);
		var right = tool('CLIC DER', cell * 6, y, cell * 1.5, tall, null);
		right.onTap = function()
		{
			rightClick = !rightClick;
			right.alpha = rightClick ? right.downAlpha : right.upAlpha;
		};

		if (!panelOpen) return;

		var keys:String = switch (name)
		{
			case 'ChartingState': 'SPACE ENTER W S A D Q E Z X C V Y R F DELETE BACKSPACE';
			case 'CharacterEditorState': 'W A S D LEFT DOWN UP RIGHT I J K L Q E R F C V Z SPACE';
			case 'StageEditorState': 'W A S D LEFT DOWN UP RIGHT I J K L Q E R F SPACE';
			case 'DialogueCharacterEditorState': 'W A S D LEFT DOWN UP RIGHT I J K L Q E R H SPACE';
			case 'DialogueEditorState': 'W A S D O P SPACE';
			case 'MenuCharacterEditorState': 'LEFT DOWN UP RIGHT SPACE';
			case 'NoteSplashEditorState' | 'HoldCoverEditorState': 'LEFT DOWN UP RIGHT F R C V SPACE';
			default: 'UP DOWN LEFT RIGHT SPACE ENTER';
		}

		var list = keys.split(' ');
		var perRow = 14;
		for (i in 0...list.length)
		{
			var row = Std.int(i / perRow);
			var label = switch (list[i])
			{
				case 'LEFT': '◀';
				case 'RIGHT': '▶';
				case 'UP': '▲';
				case 'DOWN': '▼';
				case 'BACKSPACE': 'BORRAR';
				case 'DELETE': 'SUPR';
				default: list[i];
			}
			fixed(FlxKey.fromString(list[i]), label, cell * (i % perRow), y - tall * (row + 1), cell, tall);
		}

		// SHIFT, CTRL y ALT se quedan pulsados hasta volver a tocarlos
		var mods = [FlxKey.SHIFT, FlxKey.CONTROL, FlxKey.ALT];
		var names = ['SHIFT', 'CTRL', 'ALT'];
		for (i in 0...3)
		{
			var key:Int = mods[i];
			var button = tool(names[i], cell * (8 + i * 1.5), y, cell * 1.5, tall, null);
			if (held.exists(key)) button.alpha = button.downAlpha;
			button.onTap = function()
			{
				if (held.exists(key))
				{
					held.remove(key);
					send(KeyboardEvent.KEY_UP, key);
					button.alpha = button.upAlpha;
				}
				else
				{
					held.set(key, true);
					send(KeyboardEvent.KEY_DOWN, key);
					button.alpha = button.downAlpha;
				}
			};
		}
	}

	function tool(label:String, x:Float, y:Float, w:Float, h:Float, onTap:Void->Void):TouchKey
	{
		var button = new TouchKey(null, label, 0xFFD060, x, y, w, h, 0.85, 1);
		button.onTap = onTap;
		add(button);
		return button;
	}

	function wheel(label:String, delta:Int, x:Float, y:Float, w:Float, h:Float):Void
	{
		var button = tool(label, x, y, w, h, null);
		button.onHold = function()
		{
			FlxG.stage.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_WHEEL, true, false, 0, 0, null, false, false, false, false, delta));
		};
	}

	function clearModifiers():Void
	{
		for (key in held.keys()) releaseQueue.push(key);
		held = new Map();
	}

	function onMouse(e:MouseEvent):Void
	{
		if (!rightClick && !rightDown) return;
		if (Std.isOfType(e.target, TouchKey)) return;

		var down = e.type == MouseEvent.MOUSE_DOWN;
		if (!down && !rightDown) return;
		e.stopImmediatePropagation();
		rightDown = down;
		FlxG.stage.dispatchEvent(new MouseEvent(down ? MouseEvent.RIGHT_MOUSE_DOWN : MouseEvent.RIGHT_MOUSE_UP, true, false, e.stageX, e.stageY));
		if (!down)
		{
			rightClick = false;
			build(context);
		}
	}

	inline function pad(action:String, label:String, x:Float, y:Float, size:Float):Void
		add(new TouchKey(keyFor.bind(action), label, 0xFFFFFF, x, y, size, size, Math.min(1, opacity * 1.7), 1));

	function fixed(key:FlxKey, label:String, x:Float, y:Float, width:Float, ?height:Float):Void
		add(new TouchKey(function() return (key : Int), label, 0xFFFFFF, x, y, width, height != null ? height : width * 0.7, Math.min(1, opacity * 1.7), 1));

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
		if (e.touchPointID == finger)
		{
			finger = -1;
			if (!moved)
			{
				tapped = true;
				tapX = e.stageX;
				tapY = e.stageY;
			}
		}
		var button = touches.get(e.touchPointID);
		if (button == null) return;
		touches.remove(e.touchPointID);
		for (other in touches)
			if (other == button) return; // otro dedo sigue pulsando
		release(button);
	}

	/** Vuelve a dibujar los botones después de cambiar las opciones. */
	public function refresh():Void
		context = null;

	public function tapAction(action:String):Void
		taps.push(keyFor(action));

	// Los botones detienen su evento, así que aquí solo llegan toques fuera de ellos
	function onSwipeStart(e:TouchEvent):Void
	{
		// El toque más nuevo manda: si se perdió el final de otro, no se queda atascado
		if (context != 'menu' || FilePicker.current != null) return;
		finger = e.touchPointID;
		startX = e.stageX;
		startY = e.stageY;
		moved = false;
	}

	function onSwipeMove(e:TouchEvent):Void
	{
		if (e.touchPointID != finger) return;
		var step:Float = FlxG.stage.stageHeight / 9;
		var dx = e.stageX - startX;
		var dy = e.stageY - startY;

		if (Math.abs(dy) >= step && Math.abs(dy) >= Math.abs(dx)) tapAction(dy < 0 ? 'ui_down' : 'ui_up');
		else if (Math.abs(dx) >= step * 1.5) tapAction(dx < 0 ? 'ui_left' : 'ui_right');
		else return;

		moved = true;
		startX = e.stageX;
		startY = e.stageY;
	}

	function press(button:TouchKey):Void
	{
		if (button.heldKey != -1) return;
		if (button.getKey == null) // botón de herramienta
		{
			if (button.onHold != null)
			{
				button.heldKey = 0;
				button.holdTime = 0.35;
				button.alpha = button.downAlpha;
				button.onHold();
			}
			else if (button.onTap != null) button.onTap();
			return;
		}
		var key = button.getKey();
		if (key <= 0) return;
		if (button.vibrate) lime.ui.Haptic.vibrate(0, 20);
		button.heldKey = key;
		button.alpha = button.downAlpha;
		button.squash(true);
		releaseQueue.remove(key);
		if (Controls.instance != null) Controls.instance.controllerMode = false;
		send(KeyboardEvent.KEY_DOWN, key);
	}

	function release(button:TouchKey):Void
	{
		if (button.heldKey == -1) return;
		if (button.heldKey > 0) releaseQueue.push(button.heldKey);
		button.squash(false);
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
	public var holdTime:Float = 0;
	public var vibrate:Bool = false;
	var art:Sprite;
	public var onTap:Void->Void;
	public var onHold:Void->Void;
	public var upAlpha:Float;
	public var downAlpha:Float;

	/** El botón se encoge un poco mientras está pulsado. */
	public function squash(down:Bool):Void
		if (art != null) art.scaleX = art.scaleY = down ? 0.88 : 1;

	public function new(getKey:Void->Int, label:String, color:Int, x:Float, y:Float, w:Float, h:Float, upAlpha:Float, downAlpha:Float, gradient:Bool = false)
	{
		super();
		this.getKey = getKey;
		this.upAlpha = upAlpha;
		this.downAlpha = downAlpha;
		this.x = x;
		this.y = y;

		if (label == '') // carriles del hitbox
		{
			if (gradient)
			{
				// Transparente arriba y con color abajo, como en P-Slice
				var matrix = new openfl.geom.Matrix();
				matrix.createGradientBox(w, h, Math.PI / 2);
				graphics.beginGradientFill(LINEAR, [color, color], [0.05, 1], [0, 255], matrix);
			}
			else graphics.beginFill(color);
			graphics.lineStyle(6, color);
			graphics.drawRoundRect(6, 6, w - 12, h - 12, 36, 36);
			graphics.endFill();
		}
		else
		{
			// Zona táctil de todo el rectángulo, aunque el dibujo tenga huecos
			graphics.beginFill(0, 0.001);
			graphics.drawRect(0, 0, w, h);
			graphics.endFill();

			art = new Sprite();
			art.mouseEnabled = false;
			art.mouseChildren = false;
			art.x = w / 2;
			art.y = h / 2;
			ButtonArt.draw(art, label, color, w, h);
			addChild(art);
		}
		alpha = upAlpha;
	}
}
