package mobile;

import states.PlayState;
import objects.StrumNote;

/** Disposición de la partida con las flechas de V-Slice. */
@:access(states.PlayState)
class MobileLayout
{
	public static inline function isVSlice():Bool
		return ClientPrefs.data.mobileControls == 'V-Slice Arrows';

	/** Flechas propias abajo y separadas; las del rival, pequeñas en la esquina. */
	public static function strum(arrow:StrumNote, i:Int, player:Int):Void
	{
		if (!isVSlice()) return;
		if (player == 1)
		{
			arrow.x = FlxG.width / 2 + (i - 1.5) * 230 - arrow.width / 2;
			arrow.y = FlxG.height - 170;
			arrow.downScroll = true;
		}
		else
		{
			arrow.x = 30 + i * 100;
			arrow.y = 130;
			arrow.downScroll = false;
		}
	}

	/** La barra de vida sube para no quedar debajo de los dedos. */
	public static function hud(game:PlayState):Void
	{
		if (!isVSlice() || game.healthBar == null) return;
		var y = FlxG.height * 0.11;
		game.healthBar.y = y;
		game.iconP1.y = y - 75;
		game.iconP2.y = y - 75;
		game.scoreTxt.y = y + 40;
		game.botplayTxt.y = y + 70;
	}
}
