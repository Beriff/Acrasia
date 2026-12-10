using Godot;
using System;

public partial class LoadingMenuHandler : CanvasLayer
{
	public event Action FadedIn = delegate{};
	public static LoadingMenuHandler CreateLoadingMenu(Node parent)
	{
		var scene = ResourceLoader
		.Load<PackedScene>("res://scenes/ui/Loading.tscn")
		.Instantiate<LoadingMenuHandler>();
		parent.AddChild(scene);
		return scene;
	}

	[Export] public ColorRect Background;
	private Tween _appearTween;
	public override void _Ready()
	{
		(_appearTween = CreateTween())
		.TweenProperty(Background, "modulate", Colors.White, 1f)
		.From(Colors.Transparent)
		.Finished += () => FadedIn();
	}

	public void MakeDisappear(float timing = 1f)
	{
		if(_appearTween.IsValid())
			_appearTween.Kill();

		CreateTween().TweenProperty(Background, "modulate", Colors.Transparent, timing)
		.Finished += QueueFree;
	}
}
