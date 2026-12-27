package mobile;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxObject;

/** Tocar directamente las opciones de los menús. */
@:access(flixel.FlxBasic)
@:access(flixel.group.FlxTypedGroup)
@:access(states.MainMenuState)
@:access(states.FreeplayState)
@:access(states.StoryMenuState)
@:access(states.CreditsState)
@:access(states.AchievementsMenuState)
@:access(states.editors.MasterEditorMenu)
@:access(substates.PauseSubState)
@:access(substates.ResetScoreSubState)
@:access(backend.ModSelectorSubstate)
@:access(options.OptionsState)
@:access(options.BaseOptionsMenu)
class MenuTouch
{
	// Punto tocado, en coordenadas del juego (1280x720)
	static var tx:Float = 0;
	static var ty:Float = 0;

	public static function tap(controls:TouchControls, stageX:Float, stageY:Float):Void
	{
		tx = (stageX - FlxG.game.x) / FlxG.scaleMode.scale.x;
		ty = (stageY - FlxG.game.y) / FlxG.scaleMode.scale.y;

		var state:Dynamic = FlxG.state;
		while (state.subState != null) state = state.subState;

		if (Std.isOfType(state, states.MainMenuState)) mainMenu(controls, cast state);
		else if (Std.isOfType(state, states.FreeplayState))
		{
			var menu:states.FreeplayState = cast state;
			list(controls, menu, cast menu.grpSongs, states.FreeplayState.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, states.StoryMenuState))
		{
			var menu:states.StoryMenuState = cast state;
			if (hit(menu.leftArrow, menu)) controls.tapAction('ui_left');
			else if (hit(menu.rightArrow, menu)) controls.tapAction('ui_right');
			else list(controls, menu, cast menu.grpWeekText, states.StoryMenuState.curWeek, function(d) menu.changeWeek(d));
		}
		else if (Std.isOfType(state, options.OptionsState))
		{
			var menu:options.OptionsState = cast state;
			list(controls, menu, cast menu.grpOptions, options.OptionsState.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, options.BaseOptionsMenu)) optionList(controls, cast state);
		else if (Std.isOfType(state, states.CreditsState))
		{
			var menu:states.CreditsState = cast state;
			list(controls, menu, cast menu.grpOptions, menu.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, states.editors.MasterEditorMenu))
		{
			var menu:states.editors.MasterEditorMenu = cast state;
			list(controls, menu, cast menu.grpTexts, menu.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, substates.PauseSubState))
		{
			var menu:substates.PauseSubState = cast state;
			list(controls, menu, cast menu.grpMenuShit, menu.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, backend.ModSelectorSubstate))
		{
			var menu:backend.ModSelectorSubstate = cast state;
			list(controls, menu, cast menu.grpMods, menu.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, substates.ResetScoreSubState))
		{
			// Mitad inferior: izquierda = sí, derecha = no
			var menu:substates.ResetScoreSubState = cast state;
			if (ty < FlxG.height / 2) return;
			if ((tx < FlxG.width / 2) != menu.onYes) controls.tapAction('ui_left');
			controls.tapAction('accept');
		}
		else if (Std.isOfType(state, states.AchievementsMenuState))
		{
			var menu:states.AchievementsMenuState = cast state;
			var icons:Array<Dynamic> = cast menu.grpOptions.group.members;
			for (i in 0...icons.length)
				if (hit(icons[i], menu))
				{
					// Cuadrícula de 4 columnas
					var rows = Std.int(i / 4) - Std.int(menu.curSelected / 4);
					var columns = i % 4 - menu.curSelected % 4;
					for (j in 0...Std.int(Math.abs(rows))) controls.tapAction(rows > 0 ? 'ui_down' : 'ui_up');
					for (j in 0...Std.int(Math.abs(columns))) controls.tapAction(columns > 0 ? 'ui_right' : 'ui_left');
					return;
				}
		}
		// Reintentar, diálogos, cinemáticas y el título: tocar es aceptar
		else if (Std.isOfType(state, substates.GameOverSubstate) || Std.isOfType(state, states.PlayState)
			|| Std.isOfType(state, states.TitleState)) controls.tapAction('accept');
		else if (!Std.isOfType(state, states.ModsMenuState)) // ese ya usa el toque como ratón
			alphabetList(controls, state);
	}

	static function mainMenu(controls:TouchControls, menu:states.MainMenuState):Void
	{
		for (side in [{item: menu.leftItem, column: states.MainMenuState.MainMenuColumn.LEFT}, {item: menu.rightItem, column: states.MainMenuState.MainMenuColumn.RIGHT}])
			if (side.item != null && hit(side.item, menu))
			{
				if (states.MainMenuState.curColumn == side.column) controls.tapAction('accept');
				else
				{
					states.MainMenuState.curColumn = side.column;
					menu.changeItem(0);
				}
				return;
			}

		var items:Array<Dynamic> = cast menu.menuItems.members;
		for (i in 0...items.length)
			if (hit(items[i], menu, menu.menuItems))
			{
				if (i == states.MainMenuState.curSelected && states.MainMenuState.curColumn == states.MainMenuState.MainMenuColumn.CENTER)
					controls.tapAction('accept');
				else
				{
					states.MainMenuState.curColumn = states.MainMenuState.MainMenuColumn.CENTER;
					menu.changeItem(i - states.MainMenuState.curSelected);
				}
				return;
			}
	}

	/** En las listas verticales cuenta toda la fila: se elige el texto más cercano en altura. */
	static function nearest(group:Dynamic, state:Dynamic):Int
	{
		var members:Array<Dynamic> = cast group.members;
		var best = -1;
		var distance:Float = 80;
		for (i in 0...members.length)
		{
			var item:Dynamic = members[i];
			if (item == null || !item.exists || !item.visible || item.alpha <= 0.05) continue;
			var object:FlxObject = cast item;
			var camera = cameraOf(object, group, state);
			var position = object.getScreenPosition(null, camera);
			var height = object.height > 0 ? Math.min(object.height, 120) : 70;
			var gap = Math.abs(pointY(camera) - (position.y + height / 2));
			if (gap < distance)
			{
				distance = gap;
				best = i;
			}
		}
		return best;
	}

	static function list(controls:TouchControls, state:Dynamic, group:Dynamic, selected:Int, change:Int->Void):Void
	{
		var i = nearest(group, state);
		if (i < 0) return;
		if (i == selected) controls.tapAction('accept');
		else change(i - selected);
	}

	static function optionList(controls:TouchControls, menu:options.BaseOptionsMenu):Void
	{
		var i = nearest(menu.grpOptions, menu);
		if (i < 0) return;
		if (i != menu.curSelected) menu.changeSelection(i - menu.curSelected);
		else if (menu.curOption.type == BOOL) controls.tapAction('accept');
		// Los valores se cambian tocando a la izquierda o a la derecha
		else controls.tapAction(tx < FlxG.width / 2 ? 'ui_left' : 'ui_right');
	}

	/** Menús desconocidos (incluidos los de scripts): se buscan sus textos Alphabet. */
	static function alphabetList(controls:TouchControls, state:Dynamic):Void
	{
		var texts:Array<Alphabet> = [];
		var groups:Array<Dynamic> = [];
		collect(cast state.members, state, texts, groups);

		var selected = 0;
		for (i in 0...texts.length)
			if (texts[i].alpha == 1)
			{
				selected = i;
				break;
			}

		for (i in 0...texts.length)
			if (hit(texts[i], state, groups[i]))
			{
				var step = i > selected ? 'ui_down' : 'ui_up';
				for (j in 0...Std.int(Math.abs(i - selected))) controls.tapAction(step);
				controls.tapAction('accept');
				return;
			}

		// Pantallas de título hechas con scripts: tocar en cualquier sitio
		if (texts.length == 0 && Std.isOfType(state, backend.HScriptStateLoader.HScriptState)
			&& (cast state : backend.HScriptStateLoader.HScriptState).stateName == 'TitleState')
			controls.tapAction('accept');
	}

	static function collect(members:Array<FlxBasic>, group:Dynamic, texts:Array<Alphabet>, groups:Array<Dynamic>):Void
	{
		if (members == null) return;
		for (basic in members)
		{
			if (basic == null || !basic.exists || !basic.visible) continue;
			if (Std.isOfType(basic, Alphabet))
			{
				var text:Alphabet = cast basic;
				if (text.text.length > 1)
				{
					texts.push(text);
					groups.push(group);
				}
			}
			else
			{
				var child = flixel.group.FlxGroup.resolveGroup(basic);
				if (child != null) collect(cast child.members, child, texts, groups);
			}
		}
	}

	/** La cámara con la que se dibuja: la del objeto, la de su grupo o la del submenú. */
	static function cameraOf(item:FlxBasic, group:Dynamic, state:Dynamic):FlxCamera
	{
		for (owner in ([item, group, state] : Array<Dynamic>))
		{
			if (owner == null) continue;
			var cameras = (cast owner : FlxBasic)._cameras;
			if (cameras != null && cameras.length > 0) return cameras[0];
		}
		return FlxG.camera;
	}

	static inline function pointX(camera:FlxCamera):Float
		return (tx - camera.x) / camera.zoom + camera.viewMarginX;

	static inline function pointY(camera:FlxCamera):Float
		return (ty - camera.y) / camera.zoom + camera.viewMarginY;

	static function hit(item:Dynamic, state:Dynamic, ?group:Dynamic):Bool
	{
		if (item == null || !item.exists || !item.visible) return false;
		var object:FlxObject = cast item;
		var camera = cameraOf(object, group, state);
		var position = object.getScreenPosition(null, camera);
		var height = Math.max(object.height, 60);
		var x = pointX(camera);
		var y = pointY(camera);
		return x >= position.x - 30 && x <= position.x + object.width + 30 && y >= position.y - 10 && y <= position.y + height + 10;
	}
}
