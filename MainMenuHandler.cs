using Godot;
using System;

public partial class MainMenuHandler : Node
{
	[Export] public Control DropEffect;
	[Export] public Control GameTitle;
	[Export] public Control Logo;
	private ShaderMaterial _dropEffectShader;
	// Called when the node enters the scene tree for the first time.
	public override void _Ready()
	{
		_dropEffectShader = DropEffect.Material as ShaderMaterial;
		DropEffect.Visible = false;
		GameTitle.Visible = false;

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
