package mobile;

import sys.FileSystem;
import sys.io.File;
#if android
import extension.androidtools.Permissions;
import extension.androidtools.Settings;
import extension.androidtools.os.Build.VERSION;
import extension.androidtools.os.Environment;
#end

/** Carpeta raíz del juego en Android: /storage/emulated/0/CheeseEngine/ */
class Storage
{
	public static inline var ROOT:String = '/storage/emulated/0/CheeseEngine/';
	static inline var MARKER:String = '.datos';

	public static function hasPermission():Bool
	{
		#if android
		if (VERSION.SDK_INT >= 30) return Environment.isExternalStorageManager();
		return Permissions.getGrantedPermissions().contains('android.permission.WRITE_EXTERNAL_STORAGE');
		#else
		return true;
		#end
	}

	public static function requestPermission():Void
	{
		#if android
		if (VERSION.SDK_INT >= 30) Settings.requestSetting('MANAGE_APP_ALL_FILES_ACCESS_PERMISSION');
		else Permissions.requestPermissions(['android.permission.READ_EXTERNAL_STORAGE', 'android.permission.WRITE_EXTERNAL_STORAGE']);
		#end
	}

	/** Entra en la carpeta del juego. Devuelve false si todavía no se puede escribir en ella. */
	public static function enter():Bool
	{
		if (!hasPermission()) return false;
		try
		{
			if (!FileSystem.exists(ROOT)) FileSystem.createDirectory(ROOT);
			Sys.setCwd(ROOT);
			if (!FileSystem.exists('mods')) FileSystem.createDirectory('mods');
			return true;
		}
		catch (e:Dynamic)
		{
			trace('No se puede usar $ROOT: $e');
			return false;
		}
	}

	static function stamp():String
		return lime.app.Application.current.meta.get('version') + ':' + lime.utils.Assets.list().length;

	/** true si los datos del juego ya están copiados. */
	public static function isReady():Bool
		return hasPermission() && FileSystem.exists(ROOT + MARKER) && File.getContent(ROOT + MARKER) == stamp();

	public static function markReady():Void
		File.saveContent(ROOT + MARKER, stamp());

	/**
	 * Las cargas nativas (imágenes, audio) buscan las rutas relativas dentro del APK,
	 * así que los archivos del almacenamiento necesitan la ruta completa.
	 */
	public static function abs(path:String):String
	{
		#if android
		if (path != null && path.charAt(0) != '/' && FileSystem.exists(path))
			return haxe.io.Path.addTrailingSlash(Sys.getCwd()) + path;
		#end
		return path;
	}
}
