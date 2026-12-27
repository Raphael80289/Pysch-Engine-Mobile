package states;

import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.effects.FlxFlicker;
import openfl.display.BlendMode;
import options.OptionsState;
import backend.Song;
import states.editors.MasterEditorMenu;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '0.7.3';
	public static var curSelected:Int = 0;

	// ordem no disco (de cima para baixo)
	var items:Array<String> = ['start', 'computer', 'gallery', 'credits', 'options'];

	// ajustes de posição
	static inline var DISC_X:Float = 1290;
	static inline var DISC_Y:Float = 360;
	static inline var RADIUS:Float = 290;
	static inline var STEP:Float = 35; // graus entre os botões
	static inline var VIEW_X:Float = 28;
	static inline var VIEW_W:Float = 622;

	var disc:FlxSprite;
	var arrow:FlxSprite;
	var staticFx:FlxSprite;
	var buttons:Array<FlxSprite> = [];
	var previews:Map<String, FlxSprite> = new Map();

	// EDITE OS CRÉDITOS AQUI
	static inline var CREDITOS:String = 'CRÉDITOS\n\nSeu nome - Criador\nNome 2 - Arte\nNome 3 - Música';
	var creditsGroup:FlxTypedGroup<FlxSprite>;
	var target:Int = 0;
	var shown:Float = 0;
	var confirmed:Bool = false;
	var touchStartY:Float = 0;
	var swiped:Bool = false;

	override function create()
	{
		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		persistentUpdate = persistentDraw = true;
		target = curSelected;
		shown = target;

		FlxG.sound.playMusic(Paths.music('menu'));

		var bg = image('background', 0, 0);
		bg.setGraphicSize(FlxG.width);
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);

		add(new FlxSprite(VIEW_X, 0).makeGraphic(Std.int(VIEW_W), FlxG.height, FlxColor.BLACK));

		for (id in ['start', 'options', 'credits'])
		{
			var p = image('pv_' + id, VIEW_X, 0);
			previews.set(id, p);
			add(p);
		}

		staticFx = new FlxSprite(VIEW_X, 0);
		staticFx.frames = Paths.getSparrowAtlas('irida/previewstatic');
		staticFx.animation.addByPrefix('idle', 'Static instance 1', 24, true);
		staticFx.animation.play('idle');
		staticFx.setGraphicSize(Std.int(VIEW_W), FlxG.height);
		staticFx.updateHitbox();
		staticFx.blend = BlendMode.ADD;
		add(staticFx);

		var glass = image('previewglass', VIEW_X, 0);
		glass.setGraphicSize(Std.int(VIEW_W), FlxG.height);
		glass.updateHitbox();
		glass.blend = BlendMode.MULTIPLY;
		add(glass);

		var frame = image('frame', 0, 0);
		frame.scale.set(0.66, 0.66);
		frame.updateHitbox();
		frame.setPosition(-164, -150);
		add(frame);

		disc = image('disc', 0, 0);
		disc.scale.set(0.61, 0.61);
		disc.updateHitbox();
		disc.setPosition(DISC_X - disc.width / 2, DISC_Y - disc.height / 2);
		add(disc);

		for (name in items)
		{
			var b = new FlxSprite();
			b.frames = Paths.getSparrowAtlas('irida/menubuttons');
			b.animation.addByPrefix('idle', name + '0', 24, true);
			b.animation.addByPrefix('selected', name + '1', 24, true);
			b.animation.play('idle');
			b.antialiasing = ClientPrefs.data.antialiasing;
			buttons.push(b);
			add(b);
		}

		arrow = image('selectorarrow', 0, 0);
		arrow.scale.set(0.46, 0.46);
		arrow.updateHitbox();
		arrow.setPosition(785 - arrow.width / 2, DISC_Y - arrow.height / 2);
		add(arrow);

		addSpikes('spikestop', false, 40);
		addSpikes('spikesbottom', true, -40);

		add(new FlxText(12, FlxG.height - 24, 0, 'Psych Engine v' + psychEngineVersion, 14));

		creditsGroup = new FlxTypedGroup<FlxSprite>();
		var cs = image('credits_screen', -18, 0);
		cs.setGraphicSize(0, FlxG.height);
		cs.updateHitbox();
		creditsGroup.add(cs);
		var ct = new FlxText(390, 170, 560, CREDITOS, 34);
		ct.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		creditsGroup.add(ct);
		creditsGroup.visible = false;
		add(creditsGroup);

		change(0, false);
		updateWheel();
		super.create();
	}

	function image(name:String, x:Float, y:Float):FlxSprite
	{
		var s = new FlxSprite(x, y).loadGraphic(Paths.image('irida/' + name));
		s.antialiasing = ClientPrefs.data.antialiasing;
		return s;
	}

	function addSpikes(name:String, bottom:Bool, speed:Float)
	{
		var s = new FlxBackdrop(Paths.image('irida/' + name), X);
		s.scale.set(0.6, 0.6);
		s.updateHitbox();
		s.y = bottom ? FlxG.height - s.height : 0;
		s.velocity.x = speed;
		s.antialiasing = ClientPrefs.data.antialiasing;
		add(s);
	}

	override function update(elapsed:Float)
	{
		var ratio:Float = Math.min(1, elapsed * 10);
		shown = FlxMath.lerp(shown, target, ratio);
		staticFx.alpha = FlxMath.lerp(staticFx.alpha, 0.2, Math.min(1, elapsed * 5));

		if (creditsGroup.visible)
		{
			var close:Bool = controls.BACK || controls.ACCEPT || FlxG.mouse.justReleased;
			#if android
			close = close || FlxG.android.justReleased.BACK;
			#end
			if (close)
			{
				creditsGroup.visible = false;
				confirmed = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				FlxG.sound.playMusic(Paths.music('menu'));
			}
		}
		else if (confirmed)
			disc.angle += 900 * elapsed;
		else
		{
			disc.angle = FlxMath.lerp(disc.angle, 0, ratio);

			if (controls.UI_UP_P) change(-1);
			if (controls.UI_DOWN_P) change(1);
			if (FlxG.mouse.wheel != 0) change(FlxG.mouse.wheel > 0 ? -1 : 1);
			if (controls.ACCEPT) confirm();
			handlePointer();

			var back:Bool = controls.BACK;
			#if android
			back = back || FlxG.android.justReleased.BACK;
			#end
			if (back && !confirmed)
			{
				confirmed = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}

			#if desktop
			if (controls.justPressed('debug_1'))
			{
				confirmed = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		updateWheel();
		super.update(elapsed);
	}

	function updateWheel()
	{
		var total:Int = items.length;
		for (i in 0...total)
		{
			var d:Float = (i - shown) % total;
			if (d < -total / 2) d += total;
			if (d >= total / 2) d -= total;

			var rad:Float = d * STEP * Math.PI / 180;
			var b = buttons[i];
			var size:Float = 1 - Math.min(Math.abs(d), 1) * 0.25;
			b.scale.set(size, size);
			b.updateHitbox();
			b.setPosition(DISC_X - Math.cos(rad) * RADIUS - b.width / 2, DISC_Y + Math.sin(rad) * RADIUS - b.height / 2);
			b.angle = -d * STEP;
		}
	}

	function change(dir:Int, sound:Bool = true)
	{
		target += dir;
		curSelected = ((target % items.length) + items.length) % items.length;

		for (i in 0...buttons.length)
		{
			buttons[i].animation.play(i == curSelected ? 'selected' : 'idle');
		}
		// computer e gallery não têm imagem: fica só a estática
		for (id => s in previews)
			s.visible = (id == items[curSelected]);

		disc.angle = -dir * STEP;
		staticFx.alpha = 1;
		if (sound) FlxG.sound.play(Paths.sound('scrollMenu'));
	}

	// toque no celular (ou mouse no PC)
	function handlePointer()
	{
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			pointer(t.screenX, t.screenY, t.justPressed, t.justReleased);
		#elseif FLX_MOUSE
		pointer(FlxG.mouse.screenX, FlxG.mouse.screenY, FlxG.mouse.justPressed, FlxG.mouse.justReleased);
		#end
	}

	function pointer(x:Float, y:Float, pressed:Bool, released:Bool)
	{
		if (confirmed) return;
		if (pressed)
		{
			touchStartY = y;
			swiped = false;
		}
		if (!released || swiped) return;

		// deslizar para cima/baixo gira o disco
		if (Math.abs(y - touchStartY) > 50)
		{
			swiped = true;
			change(y < touchStartY ? 1 : -1);
			return;
		}

		for (i in 0...buttons.length)
		{
			var mid = buttons[i].getMidpoint();
			if (Math.abs(x - mid.x) < 140 && Math.abs(y - mid.y) < 60)
			{
				if (i == curSelected) confirm();
				else
				{
					var diff:Int = (i - curSelected + items.length) % items.length;
					if (diff > items.length / 2) diff -= items.length;
					change(diff);
				}
				return;
			}
		}

		// tocar na prévia ou na seta também confirma
		if (x < VIEW_X + VIEW_W || (x > arrow.x && x < arrow.x + arrow.width && y > arrow.y && y < arrow.y + arrow.height))
			confirm();
	}

	function confirm()
	{
		var choice:String = items[curSelected];
		if (choice == 'gallery') // ainda sem tela
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			FlxG.camera.shake(0.005, 0.2);
			return;
		}

		confirmed = true;
		FlxG.sound.play(Paths.sound('confirm'));
		FlxFlicker.flicker(buttons[curSelected], 1, 0.06, true);

		new FlxTimer().start(1, function(_)
		{
			switch (choice)
			{
				case 'start':
					Difficulty.resetList();
					PlayState.SONG = Song.loadFromJson('irida', 'irida');
					PlayState.isStoryMode = false;
					PlayState.storyDifficulty = 1;
					LoadingState.loadAndSwitchState(new PlayState());
				case 'computer':
					MusicBeatState.switchState(new FreeplayState());
				case 'credits':
					creditsGroup.visible = true;
					FlxG.sound.playMusic(Paths.music('credits'));
				case 'options':
					OptionsState.onPlayState = false;
					if (PlayState.SONG != null)
					{
						PlayState.SONG.arrowSkin = null;
						PlayState.SONG.splashSkin = null;
						PlayState.stageUI = 'normal';
					}
					MusicBeatState.switchState(new OptionsState());
			}
		});
	}
}
