package mobile;

import options.BaseOptionsMenu;
import options.Option;

class MobileSettingsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Mobile Settings';
		rpcTitle = 'Mobile Settings Menu';

		addOption(new Option('Controles', 'Hitbox: 4 carriles. V-Slice Arrows: toca las flechas, abajo.',
			'mobileControls', STRING, ['Hitbox', 'V-Slice Arrows']));
		addOption(new Option('Hitbox extra', 'Botones extra para mecánicas: el 1 es SPACE y el 2 es SHIFT.',
			'extraHitbox', STRING, ['None', '1', '2']));
		addOption(new Option('Posicion del extra', 'Dónde se colocan los botones extra.',
			'extraPosition', STRING, ['Bottom', 'Top']));
		addOption(new Option('Estilo del hitbox', 'Degradado, color sólido o invisible.',
			'hitboxStyle', STRING, ['Gradient', 'Solid', 'Invisible']));
		percent('Opacidad del hitbox', 'Qué tanto se ve al pulsarlo.', 'hitboxAlpha', null);
		percent('Opacidad de botones', 'Cruceta y botones de los menús.', 'padAlpha', function() TouchControls.instance.refresh());
		addOption(new Option('Vibracion', 'Vibra al tocar un carril.', 'mobileVibration', BOOL));

		var awake = new Option('Pantalla encendida', 'No apaga la pantalla mientras juegas.', 'mobileKeepAwake', BOOL);
		awake.onChange = function() lime.system.System.allowScreenTimeout = !ClientPrefs.data.mobileKeepAwake;
		addOption(awake);

		super();
	}

	function percent(name:String, description:String, variable:String, onChange:Void->Void):Void
	{
		var option = new Option(name, description, variable, PERCENT);
		option.minValue = 0.1;
		option.maxValue = 1;
		option.changeValue = 0.05;
		option.decimals = 2;
		option.scrollSpeed = 1;
		if (onChange != null) option.onChange = onChange;
		addOption(option);
	}
}
