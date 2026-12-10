using Godot;
using System;
using System.Threading.Tasks;

public partial class MainMenuHandler : Node
{
	[Export] public Control DropEffect;
	[Export] public Control GameTitle;
	[Export] public Control Logo;

	// Buttons
	[Export] public MainMenuItem BeginButton;

	private ShaderMaterial _dropEffectShader;
	
	public override void _Ready()
	{
		_dropEffectShader = DropEffect.Material as ShaderMaterial;
		DropEffect.Visible = false;
		GameTitle.Visible = false;

		// bind actions for buttons
		BeginButton.ItemClicked += async () =>
		{
			var game = GetParent();

			var loadingMenu = LoadingMenuHandler.CreateLoadingMenu(game);
			loadingMenu.FadedIn += () =>
			{
				var hubScene = ResourceLoader.Load<PackedScene>("res://scenes/game/Hub.tscn");
				var hub = hubScene.Instantiate<HubHandler>();
				game.AddChild(hub);
				QueueFree();
				loadingMenu.MakeDisappear();
			};

			
		};

		PlayLogoIntro();
	}

	private void PlayLogoIntro()
	{
		Logo.Visible = true;
		Logo.Modulate = Colors.Transparent;

		Tween logoTween = CreateTween();
		
		// Fade in
		logoTween.TweenProperty(Logo, "modulate", Colors.White, 2f)
				.SetEase(Tween.EaseType.In)
				.SetTrans(Tween.TransitionType.Expo);
				
		// Fade out automatically after the fade-in completes
		logoTween.TweenInterval(2);
		logoTween.TweenProperty(Logo, "modulate", Colors.Transparent, 2f)
				.SetEase(Tween.EaseType.Out)
				.SetTrans(Tween.TransitionType.Expo);
		logoTween.TweenInterval(1);
		logoTween.Finished += () =>
		{
			DropEffect.Visible = true;
			GameTitle.Visible = true;
		};
	}

}
