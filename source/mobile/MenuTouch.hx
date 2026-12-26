package mobile;

import flixel.FlxBasic;
import flixel.FlxObject;

/** Tocar directamente las opciones de los menús. */
@:access(flixel.group.FlxTypedGroup)
@:access(states.FreeplayState)
@:access(states.StoryMenuState)
@:access(states.CreditsState)
@:access(states.editors.MasterEditorMenu)
@:access(substates.PauseSubState)
@:access(options.OptionsState)
@:access(options.BaseOptionsMenu)
class MenuTouch
{
	public static function tap(controls:TouchControls):Void
	{
		var state:Dynamic = FlxG.state;
		while (state.subState != null) state = state.subState;

		if (Std.isOfType(state, states.FreeplayState))
		{
			var menu:states.FreeplayState = cast state;
			pick(controls, cast menu.grpSongs.members, states.FreeplayState.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, states.StoryMenuState))
		{
			var menu:states.StoryMenuState = cast state;
			if (hit(menu.leftArrow)) controls.tapAction('ui_left');
			else if (hit(menu.rightArrow)) controls.tapAction('ui_right');
			else pick(controls, cast menu.grpWeekText.members, states.StoryMenuState.curWeek, function(d) menu.changeWeek(d));
		}
		else if (Std.isOfType(state, options.OptionsState))
		{
			var menu:options.OptionsState = cast state;
			pick(controls, cast menu.grpOptions.members, options.OptionsState.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, options.BaseOptionsMenu))
		{
			var menu:options.BaseOptionsMenu = cast state;
			var list:Array<Dynamic> = cast menu.grpOptions.members;
			for (i in 0...list.length)
			{
				if (!hit(list[i])) continue;
				if (i != menu.curSelected) menu.changeSelection(i - menu.curSelected);
				else if (menu.curOption.type == BOOL) controls.tapAction('accept');
				// Los valores se cambian tocando a la izquierda o a la derecha de la opción
				else controls.tapAction(FlxG.mouse.screenX < FlxG.width / 2 ? 'ui_left' : 'ui_right');
				return;
			}
		}
		else if (Std.isOfType(state, states.CreditsState))
		{
			var menu:states.CreditsState = cast state;
			pick(controls, cast menu.grpOptions.members, menu.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, states.editors.MasterEditorMenu))
		{
			var menu:states.editors.MasterEditorMenu = cast state;
			pick(controls, cast menu.grpTexts.members, menu.curSelected, function(d) menu.changeSelection(d));
		}
		else if (Std.isOfType(state, substates.PauseSubState))
		{
			var menu:substates.PauseSubState = cast state;
			pick(controls, cast menu.grpMenuShit.members, menu.curSelected, function(d) menu.changeSelection(d));
		}
		// Estos ya manejan el toque como un clic de ratón
		else if (!Std.isOfType(state, states.MainMenuState) && !Std.isOfType(state, states.ModsMenuState))
			alphabetList(controls, state);
	}

	static function pick(controls:TouchControls, list:Array<Dynamic>, selected:Int, change:Int->Void):Void
	{
		for (i in 0...list.length)
			if (hit(list[i]))
			{
				if (i == selected) controls.tapAction('accept');
				else change(i - selected);
				return;
			}
	}

	/** Menús desconocidos (incluidos los de scripts): se buscan sus textos Alphabet. */
	static function alphabetList(controls:TouchControls, state:Dynamic):Void
	{
		var list:Array<Alphabet> = [];
		collect(cast state.members, list);

		var selected = 0;
		for (i in 0...list.length)
			if (list[i].alpha == 1)
			{
				selected = i;
				break;
			}

		for (i in 0...list.length)
			if (hit(list[i]))
			{
				var step = i > selected ? 'ui_down' : 'ui_up';
				for (j in 0...Std.int(Math.abs(i - selected))) controls.tapAction(step);
				controls.tapAction('accept');
				return;
			}

		// Pantallas de título hechas con scripts: tocar en cualquier sitio
		if (list.length == 0 && Std.isOfType(state, backend.HScriptStateLoader.HScriptState)
			&& (cast state : backend.HScriptStateLoader.HScriptState).stateName == 'TitleState')
			controls.tapAction('accept');
	}

	static function collect(members:Array<FlxBasic>, list:Array<Alphabet>):Void
	{
		if (members == null) return;
		for (basic in members)
		{
			if (basic == null || !basic.exists || !basic.visible) continue;
			if (Std.isOfType(basic, Alphabet))
			{
				var text:Alphabet = cast basic;
				if (text.text.length > 1) list.push(text);
			}
			else
			{
				var group = flixel.group.FlxGroup.resolveGroup(basic);
				if (group != null) collect(cast group.members, list);
			}
		}
	}

	static function hit(item:Dynamic):Bool
	{
		if (item == null || !item.exists || !item.visible) return false;
		var object:FlxObject = cast item;
		var camera = object.cameras != null && object.cameras.length > 0 ? object.cameras[0] : FlxG.camera;
		var position = object.getScreenPosition(null, camera);
		var mouse = FlxG.mouse.getScreenPosition(camera);
		var height = Math.max(object.height, 60);
		return mouse.x >= position.x - 30 && mouse.x <= position.x + object.width + 30
			&& mouse.y >= position.y - 10 && mouse.y <= position.y + height + 10;
	}
}
