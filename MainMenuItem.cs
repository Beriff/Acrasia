using Godot;
using System;

public partial class MainMenuItem : Control
{
	[Export] public Control Selector;
	// Called when the node enters the scene tree for the first time.
	public override void _Ready()
	{
		Selector.Size = Vector2.Zero;
		MouseEntered += () =>
		{
			var tween = CreateTween()
			.SetEase(Tween.EaseType.InOut)
			.SetTrans(Tween.TransitionType.Expo);

			tween.TweenMethod(Callable.From((float t) =>
			{
				Selector.Size = Size * new Vector2(1,t) + new Vector2(4000,0);
				Selector.Position = new Vector2(-2000, Size.Y / 2f - Selector.Size.Y / 2f);
			}), 0f, 1f, .15f);
		};
		MouseExited += () =>
		{
			var tween = CreateTween()
			.SetEase(Tween.EaseType.InOut)
			.SetTrans(Tween.TransitionType.Expo);

			tween.TweenMethod(Callable.From((float t) =>
			{
				Selector.Size = Size * new Vector2(1,t) + new Vector2(4000,0);;
				Selector.Position = new Vector2(-2000, Size.Y / 2f - Selector.Size.Y / 2f);
			}), 1f, 0f, .15f);
		};
	}

	// Called every frame. 'delta' is the elapsed time since the previous frame.
	public override void _Process(double delta)
	{
	}
}
