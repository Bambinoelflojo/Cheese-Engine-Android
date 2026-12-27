package options;

/** Opciones para reducir el lag. */
class OptimizationSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Optimization';
		rpcTitle = 'Optimization Menu';

		addOption(new Option('Carga multinucleo', 'Usa varios nucleos del procesador para cargar texturas y sonidos.',
			'multithreadedCache', BOOL));
		addOption(new Option('Nucleos de carga', 'Cuantos usar. Auto deja uno libre para el juego.',
			'loaderThreads', STRING, ['Auto', '2', '3', '4', '6', '8']));
		addOption(new Option('GPU Caching', 'Guarda las texturas en la grafica y gasta menos RAM.\nAlgun script que lea pixeles puede fallar.',
			'cacheOnGPU', BOOL));

		var speed = new Option('Velocidad constante', 'Si bajan los FPS, el juego no va en camara lenta.',
			'constantSpeed', BOOL);
		speed.onChange = ClientPrefs.applyTiming;
		addOption(speed);

		super();
	}
}
